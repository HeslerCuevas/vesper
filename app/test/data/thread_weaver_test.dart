import 'dart:math' as math;

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/digest_applier.dart';
import 'package:vesper/data/dossiers/dossier_service.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/threads/contradiction_ingest.dart';
import 'package:vesper/data/threads/memory_connector.dart';
import 'package:vesper/data/threads/thread_weaver.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/card_factory.dart';

/// Spec 04 task 6.2: threads are woven when a card is digested.
void main() {
  late VesperDatabase db;
  late CardRepository cards;
  late ThreadWeaver weaver;
  final t0 = DateTime.utc(2026, 11, 1, 12);

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    cards = CardRepository(db, MediaStore(db));
    weaver = ThreadWeaver(db);
  });
  tearDown(() => db.close());

  /// A unit vector [degrees] away from the first axis: the cosine between two is known.
  Embedding at(double degrees, {String model = 'titan'}) {
    final r = degrees * math.pi / 180;
    return Embedding(model: model, dims: 2, vector: [math.cos(r), math.sin(r)]);
  }

  Future<MemoryCard> store(
    String id, {
    double? degrees,
    List<String> people = const [],
    int day = 0,
    String model = 'titan',
  }) async {
    final card =
        makeCard(
          id,
          createdAt: t0.add(Duration(days: day)),
          headline: 'Card $id',
          text: 'Text of $id',
        ).copyWith(
          entities: [for (final p in people) Entity(type: EntityType.person, name: p)],
          embedding: degrees == null ? null : at(degrees, model: model),
        );
    await cards.upsert(card);
    return card;
  }

  Future<List<ThreadRow>> threads() =>
      (db.select(db.threads)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  group('who is linked', () {
    test('cosine of at least 0.78 links, below it does not', () async {
      final card = await store('s', degrees: 0);
      await store('near', degrees: 30); // cos 30 = 0.866
      await store('far', degrees: 45); // cos 45 = 0.707
      await weaver.weave(card, const OracleResult());
      final rows = await threads();
      expect(rows, hasLength(1));
      expect(rows.single.type, 'semantic_link');
      expect({rows.single.aId, rows.single.bId}, {'s', 'near'});
      expect(rows.single.sourceCardId, 's');
      expect(rows.single.confidence, closeTo(0.866, 0.001));
    });

    test('two shared entities link, one does not', () async {
      final card = await store('s', people: ['Carlos', 'Lima']);
      await store('two', people: ['carlos', 'LIMA', 'Ana']);
      await store('one', people: ['Carlos']);
      await weaver.weave(card, const OracleResult());
      final rows = await threads();
      expect(rows.map((r) => {r.aId, r.bId}), [
        {'s', 'two'},
      ]);
      expect(rows.single.explanation, 'Both mention Carlos and Lima.');
    });

    test('an embedding from another model is never compared', () async {
      final card = await store('s', degrees: 0);
      await store('same-angle-other-model', degrees: 0, model: 'hash');
      await weaver.weave(card, const OracleResult());
      expect(await threads(), isEmpty);
    });

    test(
      'the Oracle\'s explanation is stored for its target, and only real cards are linked',
      () async {
        final card = await store('s', degrees: 0);
        await store('a', degrees: 10);
        await store('b', degrees: 80);
        await weaver.weave(
          card,
          const OracleResult(
            threads: [
              OracleThread(targetCardId: 'a', explanation: 'Both plan the same trip.'),
              OracleThread(targetCardId: 'b', explanation: 'Mentioned in the same week.'),
              OracleThread(targetCardId: 'nowhere', explanation: 'Not a card.'),
              OracleThread(targetCardId: 's', explanation: 'Itself.'),
            ],
          ),
        );
        final rows = {for (final r in await threads()) (r.aId == 's' ? r.bId : r.aId): r};
        expect(rows.keys, {'a', 'b'});
        expect(rows['a']!.explanation, 'Both plan the same trip.');
        expect(rows['b']!.explanation, 'Mentioned in the same week.');
        expect(rows['b']!.confidence, ThreadPlanner.oracleOnlyConfidence);
      },
    );
  });

  group('limits and repeats', () {
    test('at most five threads leave a card, best first', () async {
      final card = await store('s', degrees: 0);
      for (var i = 0; i < 8; i++) {
        await store('o$i', degrees: 5.0 + i * 3);
      }
      await weaver.weave(card, const OracleResult());
      final rows = await threads();
      expect(rows, hasLength(5));
      expect(rows.map((r) => r.aId == 's' ? r.bId : r.aId).toSet(), {'o0', 'o1', 'o2', 'o3', 'o4'});
    });

    test('a card that already has five links is not given a sixth by a newcomer', () async {
      final hub = await store('hub', degrees: 0);
      for (var i = 0; i < 5; i++) {
        await store('f$i', degrees: 100.0 + i);
        await db
            .into(db.threads)
            .insert(
              ThreadsCompanion.insert(
                id: 'fix$i',
                aId: 'f$i',
                bId: 'hub',
                sourceCardId: 'f$i',
                type: 'semantic_link',
                confidence: 0.9,
                createdAt: t0,
              ),
            );
      }
      final newcomer = await store('newcomer', degrees: 2);
      await weaver.weave(newcomer, const OracleResult());
      expect((await threads()).where((t) => t.sourceCardId == 'newcomer'), isEmpty);
      expect(hub.id, 'hub');
    });

    test('weaving the same card again changes nothing', () async {
      final card = await store('s', degrees: 0, people: ['Carlos', 'Lima']);
      await store('a', degrees: 20);
      await store('b', people: ['Carlos', 'Lima']);
      await weaver.weave(card, const OracleResult());
      final first = [for (final t in await threads()) (t.id, t.aId, t.bId, t.confidence)];
      await weaver.weave(card, const OracleResult());
      await weaver.weave(card, const OracleResult());
      expect([for (final t in await threads()) (t.id, t.aId, t.bId, t.confidence)], first);
      expect(first, hasLength(2));
    });

    test('a link another card made is kept once, from either side', () async {
      final older = await store('older', degrees: 0);
      final newer = await store('newer', degrees: 10, day: 1);
      await weaver.weave(newer, const OracleResult());
      await weaver.weave(older, const OracleResult());
      final rows = await threads();
      expect(rows, hasLength(1), reason: 'one row per unordered pair');
      expect(rows.single.sourceCardId, 'newer');
    });

    test('deleting a card removes its threads and no others', () async {
      final card = await store('s', degrees: 0);
      await store('a', degrees: 10);
      await store('b', degrees: 12);
      await weaver.weave(card, const OracleResult());
      await weaver.weave((await cards.get('a'))!, const OracleResult());
      await (db.delete(db.cards)..where((c) => c.id.equals('a'))).go();
      final rows = await threads();
      expect(rows, isNotEmpty);
      for (final r in rows) {
        expect({r.aId, r.bId}, isNot(contains('a')));
      }
    });
  });

  group('the schema', () {
    test('keeps a_id < b_id and UNIQUE (a_id, b_id, type) in the stored table', () async {
      final sql = await db
          .customSelect("SELECT sql FROM sqlite_master WHERE name = 'threads'")
          .map((r) => r.read<String>('sql'))
          .getSingle();
      expect(sql, contains('CHECK (a_id < b_id)'));
      expect(sql, contains('UNIQUE ("a_id", "b_id", "type")'));
    });
  });

  group('wired into the digest applier', () {
    test('a live digestion with no Oracle answer still weaves its links', () async {
      await store('old', degrees: 0);
      await store('new');
      final applier = DigestApplier(
        db: db,
        cards: cards,
        onOracle: MemoryConnector(
          weaver: weaver,
          contradictions: ContradictionIngest(db, cards),
          dossiers: DossierService(db),
        ).onOracle,
      );
      final outcome = await applier.apply(
        DigestResult(
          jobId: 'j',
          cardId: 'new',
          status: JobStatus.done,
          steps: {for (final s in DigestStep.values) s: StepStatus.ok},
          embedding: at(15),
        ),
        requestedSteps: const [DigestStep.embed],
      );
      expect(outcome, isNotNull);
      final rows = await threads();
      expect(rows.map((r) => {r.aId, r.bId}), [
        {'new', 'old'},
      ]);
    });

    test('a re-digestion with a new Oracle explanation updates the link', () async {
      await store('old', degrees: 0);
      await store('new', degrees: 10, day: 1);
      final applier = DigestApplier(
        db: db,
        cards: cards,
        onOracle: MemoryConnector(
          weaver: weaver,
          contradictions: ContradictionIngest(db, cards),
          dossiers: DossierService(db),
        ).onOracle,
      );
      DigestResult result(String why) => DigestResult(
        jobId: 'j',
        cardId: 'new',
        status: JobStatus.done,
        steps: {for (final s in DigestStep.values) s: StepStatus.ok},
        embedding: at(10),
        oracle: OracleResult(
          threads: [OracleThread(targetCardId: 'old', explanation: why)],
        ),
      );
      await applier.apply(result('First reading.'), requestedSteps: const [DigestStep.oracle]);
      await applier.apply(result('Second reading.'), requestedSteps: const [DigestStep.oracle]);
      final rows = await threads();
      expect(rows, hasLength(1));
      expect(rows.single.explanation, 'Second reading.');
    });

    test('a failing stage is logged and does not fail the digestion', () async {
      await store('c1');
      final logged = <String>[];
      final applier = DigestApplier(
        db: db,
        cards: cards,
        onOracle: MemoryConnector(
          weaver: _BrokenWeaver(db),
          contradictions: ContradictionIngest(db, cards),
          dossiers: DossierService(db),
          log: logged.add,
        ).onOracle,
      );
      final outcome = await applier.apply(
        DigestResult(
          jobId: 'j',
          cardId: 'c1',
          status: JobStatus.done,
          steps: {for (final s in DigestStep.values) s: StepStatus.ok},
          headline: 'Kept',
        ),
        requestedSteps: const [DigestStep.archivist],
      );
      expect(outcome, isNotNull);
      expect((await cards.get('c1'))!.headline, 'Kept');
      expect(logged.single, contains('threads failed'));
    });
  });
}

class _BrokenWeaver extends ThreadWeaver {
  _BrokenWeaver(super.db);

  @override
  Future<List<String>> weave(MemoryCard card, OracleResult oracle) =>
      throw const FormatException('broken');
}
