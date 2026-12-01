import 'package:clock/clock.dart';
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
import 'package:vesper/features/contradictions/contradiction_providers.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/card_factory.dart';

/// Spec 04 tasks 7.1 and 7.3: contradictions become threads, and settling one deletes nothing.
void main() {
  late VesperDatabase db;
  late CardRepository cards;
  late ContradictionIngest ingest;
  final older = DateTime.utc(2026, 11, 1, 12);
  final newer = DateTime.utc(2026, 11, 22, 12);

  setUp(() async {
    db = VesperDatabase(NativeDatabase.memory());
    cards = CardRepository(db, MediaStore(db));
    ingest = ContradictionIngest(db, cards);
    await cards.upsert(
      makeCard(
        'old',
        createdAt: older,
        headline: 'Coffee rule',
        text: 'Rule for the month: no coffee after 3 pm. Sleep comes first.',
      ),
    );
    await cards.upsert(
      makeCard(
        'new',
        createdAt: newer,
        headline: 'Coffee, again',
        text: 'Honestly, coffee is fine after lunch if I sleep well.',
      ),
    );
  });
  tearDown(() => db.close());

  OracleContradiction oracle({
    String target = 'old',
    double confidence = 0.9,
    String newSpan = 'coffee is fine after lunch',
    String oldSpan = 'no coffee after 3 pm',
  }) => OracleContradiction(
    targetCardId: target,
    confidence: confidence,
    newSpan: newSpan,
    oldSpan: oldSpan,
    explanation: 'You changed your mind about coffee.',
  );

  Future<MemoryCard> card(String id) async => (await cards.get(id))!;
  Future<List<ThreadRow>> rows() =>
      (db.select(db.threads)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  group('which contradictions become threads', () {
    test('a confident one with both spans in place is stored with its quotes', () async {
      await ingest.apply(await card('new'), OracleResult(contradictions: [oracle()]));
      final stored = await rows();
      expect(stored, hasLength(1));
      final t = stored.single;
      expect(t.type, 'contradiction');
      expect({t.aId, t.bId}, {'new', 'old'});
      expect(t.aId.compareTo(t.bId) < 0, isTrue);
      expect(t.sourceCardId, 'new', reason: 'the newer card carries the badge');
      expect(t.confidence, 0.9);
      expect(t.explanation, 'You changed your mind about coffee.');
      expect(t.quotes, {
        'sourceSpan': 'coffee is fine after lunch',
        'targetSpan': 'no coffee after 3 pm',
      });
      expect(t.resolution, isNull);
    });

    test('below 0.7 is dropped, exactly 0.7 is kept', () async {
      await ingest.apply(
        await card('new'),
        OracleResult(contradictions: [oracle(confidence: 0.69)]),
      );
      expect(await rows(), isEmpty);
      await ingest.apply(
        await card('new'),
        OracleResult(contradictions: [oracle(confidence: 0.7)]),
      );
      expect(await rows(), hasLength(1));
    });

    test('a span that is not in its card drops the contradiction without a trace', () async {
      for (final bad in [
        oracle(newSpan: 'tea is better'),
        oracle(oldSpan: 'never any coffee'),
        oracle(newSpan: 'no coffee after 3 pm', oldSpan: 'coffee is fine after lunch'),
        oracle(target: 'nowhere'),
        oracle(target: 'new'),
      ]) {
        await ingest.apply(await card('new'), OracleResult(contradictions: [bad]));
      }
      expect(await rows(), isEmpty);
    });

    test('the stored quotes are real substrings of the cards, in their own spelling', () async {
      await cards.upsert(
        makeCard(
          'old',
          createdAt: older,
          headline: 'Coffee rule',
          text: 'Rule for the month:\nNo  Coffee\nafter 3 PM.',
        ),
      );
      await ingest.apply(await card('new'), OracleResult(contradictions: [oracle()]));
      final quotes = (await rows()).single.quotes!;
      expect('Rule for the month:\nNo  Coffee\nafter 3 PM.', contains(quotes['targetSpan']));
      expect(quotes['targetSpan'], 'No  Coffee\nafter 3 PM');
    });

    test('two proposals for the same card keep the more confident one', () async {
      await ingest.apply(
        await card('new'),
        OracleResult(contradictions: [oracle(confidence: 0.75), oracle(confidence: 0.95)]),
      );
      expect((await rows()).single.confidence, 0.95);
    });

    test('digesting again updates the thread and does not duplicate it', () async {
      await ingest.apply(
        await card('new'),
        OracleResult(contradictions: [oracle(confidence: 0.8)]),
      );
      await ingest.apply(
        await card('new'),
        OracleResult(contradictions: [oracle(confidence: 0.85)]),
      );
      final stored = await rows();
      expect(stored, hasLength(1));
      expect(stored.single.confidence, 0.85);
    });
  });

  group('which card carries the badge', () {
    test('when the digested card is the older one, the newer card is the source', () async {
      // The Oracle always calls the digested card's quote "new", so the roles are swapped.
      await ingest.apply(
        await card('old'),
        OracleResult(
          contradictions: [
            oracle(
              target: 'new',
              newSpan: 'no coffee after 3 pm',
              oldSpan: 'coffee is fine after lunch',
            ),
          ],
        ),
      );
      final t = (await rows()).single;
      expect(t.sourceCardId, 'new');
      expect(t.quotes, {
        'sourceSpan': 'coffee is fine after lunch',
        'targetSpan': 'no coffee after 3 pm',
      });
      final c = Contradiction.fromRow(t);
      expect(c.newerCardId, 'new');
      expect(c.olderCardId, 'old');
      expect(c.newSpan, 'coffee is fine after lunch');
    });
  });

  group('dismissing and resolving (Requirement 10.4)', () {
    late ContradictionActions actions;
    late String threadId;

    setUp(() async {
      actions = ContradictionActions(db);
      await ingest.apply(await card('new'), OracleResult(contradictions: [oracle()]));
      threadId = (await rows()).single.id;
    });

    test('dismiss hides the flag and deletes nothing', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 30)), () => actions.dismiss(threadId));
      final c = Contradiction.fromRow((await rows()).single);
      expect(c.isDismissed, isTrue);
      expect(c.isActive, isFalse);
      expect(await cards.count(), 2);
      expect(await card('new'), isNotNull);
      expect(await card('old'), isNotNull);
    });

    test('resolve records the note and the time, and deletes nothing', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 30, 9)), () => actions.resolve(threadId));
      final c = Contradiction.fromRow((await rows()).single);
      expect(c.isResolved, isTrue);
      expect(c.resolution!.note, 'I changed my mind');
      expect(c.resolution!.at, DateTime.utc(2026, 11, 30, 9));
      expect(await cards.count(), 2);
    });

    test('a later digestion does not reopen what the user settled', () async {
      await actions.dismiss(threadId);
      await ingest.apply(
        await card('new'),
        OracleResult(contradictions: [oracle(confidence: 0.99)]),
      );
      final stored = await rows();
      expect(stored, hasLength(1));
      expect(Contradiction.fromRow(stored.single).isDismissed, isTrue);
      expect(stored.single.confidence, 0.9, reason: 'the settled thread is left as it was');
    });

    test('reopen puts a settled contradiction back', () async {
      await actions.resolve(threadId);
      await actions.reopen(threadId);
      expect(Contradiction.fromRow((await rows()).single).isActive, isTrue);
    });

    test('the thread goes with the card when the card expires, like any thread', () async {
      await (db.delete(db.cards)..where((c) => c.id.equals('old'))).go();
      expect(await rows(), isEmpty);
    });
  });

  group('wired into the digest applier', () {
    test('a digestion that returns a contradiction stores it', () async {
      final applier = DigestApplier(
        db: db,
        cards: cards,
        onOracle: MemoryConnector(
          weaver: ThreadWeaver(db),
          contradictions: ingest,
          dossiers: DossierService(db),
        ).onOracle,
      );
      await applier.apply(
        DigestResult(
          jobId: 'j',
          cardId: 'new',
          status: JobStatus.done,
          steps: {for (final s in DigestStep.values) s: StepStatus.ok},
          oracle: OracleResult(contradictions: [oracle()]),
        ),
        requestedSteps: const [DigestStep.oracle],
      );
      final stored = (await rows()).where((t) => t.type == 'contradiction');
      expect(stored, hasLength(1));
    });
  });
}
