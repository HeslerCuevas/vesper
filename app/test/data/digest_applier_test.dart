import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/digest_applier.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  late VesperDatabase db;
  late MediaStore media;
  late CardRepository cards;
  late DigestApplier applier;

  // Tuesday 2026-11-24 16:10 at UTC-04:00.
  final start = DateTime.utc(2026, 11, 24, 20, 10);
  const offset = Duration(hours: -4);
  const allSteps = [
    DigestStep.archivist,
    DigestStep.chronomancer,
    DigestStep.oracle,
    DigestStep.embed,
  ];

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    media = MediaStore(db);
    cards = CardRepository(db, media);
    applier = DigestApplier(db: db, cards: cards);
  });
  tearDown(() => db.close());

  Future<MemoryCard> capture(
    String text, {
    String id = 'c1',
    List<CaptureAttachment> attachments = const [],
  }) => cards.insertCapture(
    CaptureDraft(text: text, attachments: attachments),
    now: start,
    utcOffset: offset,
    id: id,
  );

  DigestResult result(
    String cardId, {
    Map<DigestStep, StepStatus>? steps,
    String? headline,
    String? summary,
    List<String>? tags,
    List<ExtractedAction>? actions,
    ExpiryProposal? expiry,
    StructuredTable? table,
    Embedding? embedding,
    List<TranscriptSegment>? transcript,
    BrainDumpTopics? brainDump,
    List<Entity>? entities,
  }) => DigestResult(
    jobId: 'job1',
    cardId: cardId,
    status: JobStatus.done,
    steps: steps ?? {for (final s in allSteps) s: StepStatus.ok},
    headline: headline,
    summary: summary,
    topicTags: tags,
    actionItems: actions,
    expiry: expiry,
    structuredTable: table,
    embedding: embedding,
    transcriptSegments: transcript,
    brainDump: brainDump,
    entities: entities,
  );

  Future<MemoryCard> read(String id) async => (await cards.get(id))!;

  group('merge rules', () {
    test('raw inputs stay exactly as captured (GR-04)', () async {
      final before = await capture('Remember to call Maya tomorrow at 8pm');
      await applier.apply(
        result('c1', headline: 'Call Maya', summary: 'A reminder.', tags: ['maya']),
        requestedSteps: allSteps,
      );
      final after = await read('c1');
      expect(after.rawInputs, before.rawInputs);
      expect(after.createdAt, before.createdAt);
      expect(after.headline, 'Call Maya');
      expect(after.digestion.status, DigestionStatus.indexed);
      expect(after.digestion.mode, DigestionMode.remote);
    });

    test('a headline and tags the user edited are kept, the rest is replaced', () async {
      final card = await capture('Remember to call Maya tomorrow at 8pm');
      await cards.upsert(
        card.copyWith(
          headline: 'My own title',
          topicTags: const ['mine'],
          userEdited: const UserEdited(headline: true, tags: true),
        ),
      );
      await applier.apply(
        result('c1', headline: 'Crew title', summary: 'Crew summary', tags: ['crew']),
        requestedSteps: allSteps,
      );
      final after = await read('c1');
      expect(after.headline, 'My own title');
      expect(after.topicTags, ['mine']);
      expect(after.summary, 'Crew summary');
    });

    test('a partial result adds to the card and erases nothing', () async {
      final card = await capture('Remember to call Maya tomorrow at 8pm');
      await cards.upsert(
        card.copyWith(
          summary: 'Old summary',
          entities: const [Entity(type: EntityType.person, name: 'Maya')],
        ),
      );
      await applier.apply(
        result(
          'c1',
          headline: 'Crew headline',
          steps: {
            DigestStep.archivist: StepStatus.ok,
            DigestStep.chronomancer: StepStatus.failed,
            DigestStep.oracle: StepStatus.skipped,
            DigestStep.embed: StepStatus.ok,
          },
        ),
        requestedSteps: allSteps,
      );
      final after = await read('c1');
      expect(after.summary, 'Old summary');
      expect(after.entities.single.name, 'Maya');
      expect(after.headline, 'Crew headline');
    });

    test('a requested step the result does not mention counts as failed', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      final outcome = await applier.apply(
        result('c1', headline: 'x', steps: {DigestStep.archivist: StepStatus.ok}),
        requestedSteps: allSteps,
      );
      expect(outcome!.failedSteps, [DigestStep.chronomancer, DigestStep.oracle, DigestStep.embed]);
      expect((await read('c1')).digestion.failedSteps, outcome.failedSteps);
    });

    test('a retry clears the steps it re-ran and keeps the ones it did not', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      await applier.apply(
        result(
          'c1',
          steps: {
            DigestStep.archivist: StepStatus.failed,
            DigestStep.chronomancer: StepStatus.failed,
            DigestStep.oracle: StepStatus.ok,
            DigestStep.embed: StepStatus.ok,
          },
        ),
        requestedSteps: allSteps,
      );
      final outcome = await applier.apply(
        result('c1', steps: {DigestStep.archivist: StepStatus.ok}),
        requestedSteps: [DigestStep.archivist],
      );
      expect(outcome!.failedSteps, [DigestStep.chronomancer]);
    });

    test('an unusable embedding is ignored', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      await applier.apply(
        result(
          'c1',
          embedding: const Embedding(model: 'm', dims: 4, vector: [1, 2]),
        ),
        requestedSteps: allSteps,
      );
      expect(await cards.embeddingFor('c1'), isNull);
    });

    test('a card that was deleted meanwhile is skipped', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      await db.delete(db.cards).go();
      expect(await applier.apply(result('c1'), requestedSteps: allSteps), isNull);
    });
  });

  group('action items', () {
    Future<List<ActionItemRow>> items() =>
        (db.select(db.actionItems)..orderBy([(a) => OrderingTerm.asc(a.id)])).get();

    test('Chronomancer items replace untouched Scribe items, with dates re-validated', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      expect((await items()).single.origin, 'scribe');

      await applier.apply(
        result(
          'c1',
          actions: [
            ExtractedAction(
              title: 'Call Maya',
              contextSnippet: 'call Maya tomorrow at 8pm',
              // The model got the date wrong; the resolver says tomorrow at 8pm.
              dueDate: DateTime.utc(2026, 12, 1),
              dueGranularity: DueGranularity.day,
            ),
          ],
        ),
        requestedSteps: allSteps,
      );

      final rows = await items();
      expect(rows.single.id, 'c1_c0');
      expect(rows.single.origin, 'chronomancer');
      expect(rows.single.title, 'Call Maya');
      expect(rows.single.dueDate, DateTime.utc(2026, 11, 26));
      expect(rows.single.dueGranularity, 'time');
      expect(rows.single.status, 'open');
    });

    test('an item the user touched stays exactly as it is', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      final scribe = (await items()).single;
      await (db.update(db.actionItems)..where((a) => a.id.equals(scribe.id))).write(
        ActionItemsCompanion(
          status: Value(ActionStatus.completed.name),
          completedAt: Value(start.add(const Duration(hours: 1))),
          updatedAt: Value(start.add(const Duration(hours: 1))),
        ),
      );

      await applier.apply(
        result(
          'c1',
          actions: [
            const ExtractedAction(title: 'Call Maya tomorrow at 8pm'),
            const ExtractedAction(title: 'Book the florist'),
          ],
        ),
        requestedSteps: allSteps,
      );

      final rows = await items();
      expect([for (final r in rows) r.title], ['Call Maya tomorrow at 8pm', 'Book the florist']);
      expect(rows.first.id, scribe.id);
      expect(rows.first.status, 'completed');
      expect(rows.first.origin, 'scribe', reason: 'untouched by the crew, so no duplicate either');
      expect(rows.last.origin, 'chronomancer');
    });

    test('an item the user created is never replaced', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      await db
          .into(db.actionItems)
          .insert(
            ActionItemsCompanion.insert(
              id: 'c1_mine',
              sourceCardId: 'c1',
              title: 'Mine',
              status: 'open',
              origin: ActionOrigin.user.name,
              appliedCommandIds: const [],
              createdAt: start,
              updatedAt: start,
            ),
          );
      await applier.apply(result('c1', actions: const []), requestedSteps: allSteps);
      expect([for (final r in await items()) r.id], ['c1_mine']);
    });

    test('a failed Chronomancer leaves the Scribe items alone', () async {
      await capture('Remember to call Maya tomorrow at 8pm');
      await applier.apply(result('c1', headline: 'x'), requestedSteps: allSteps);
      expect((await items()).single.origin, 'scribe');
    });

    test('a goal keeps up to five ten-minute micro-steps', () async {
      await capture('Learn to play the cello this year');
      await applier.apply(
        result(
          'c1',
          actions: const [
            ExtractedAction(
              title: 'Learn the cello',
              isGoal: true,
              microSteps: ['a', 'b', 'c', 'd', 'e', 'f'],
            ),
          ],
        ),
        requestedSteps: allSteps,
      );
      final steps = await (db.select(
        db.microSteps,
      )..orderBy([(s) => OrderingTerm.asc(s.ord)])).get();
      expect(steps, hasLength(5));
      expect(steps.first.title, 'a');
      expect(steps.first.minutes, 10);
      expect((await items()).single.isGoal, isTrue);
    });
  });

  group('expiry (GR-03)', () {
    final proposal = ExpiryProposal(
      expiresAt: DateTime.utc(2026, 11, 25, 20, 10),
      sourceSpan: 'for 24 hours',
    );

    test('is accepted only when the words state an expiry intent', () async {
      await capture('Wifi password for 24 hours: moonlit-42', id: 'a');
      await capture('Dinner with Maya on Friday', id: 'b');
      // The Scribe already proposed one for "a"; clear it to test the crew's path.
      await cards.setExpiry('a', null);

      await applier.apply(result('a', expiry: proposal), requestedSteps: allSteps);
      await applier.apply(result('b', expiry: proposal), requestedSteps: allSteps);

      expect((await read('a')).expiresAt, proposal.expiresAt);
      expect((await read('b')).expiresAt, isNull, reason: 'no intent in the words, no expiry');
    });

    test('never replaces an expiry the card already has', () async {
      await capture('Wifi password for 24 hours: moonlit-42');
      final scribeExpiry = (await read('c1')).expiresAt;
      expect(scribeExpiry, isNotNull);
      await applier.apply(
        result(
          'c1',
          expiry: ExpiryProposal(expiresAt: DateTime.utc(2026, 12, 30), sourceSpan: 'x'),
        ),
        requestedSteps: allSteps,
      );
      expect((await read('c1')).expiresAt, scribeExpiry);
    });
  });

  group('structured table', () {
    test('a valid table is stored and short rows read as the unknown marker', () async {
      await capture('Comparing two phones out loud');
      await applier.apply(
        result(
          'c1',
          table: const StructuredTable(
            headers: ['Phone', 'Price'],
            rows: [
              ['Pixel', r'$600'],
              ['Galaxy'],
            ],
          ),
        ),
        requestedSteps: allSteps,
      );
      expect((await read('c1')).structuredTable!.rows.last, ['Galaxy', '—']);
    });

    test('a table that cannot be drawn is dropped, not stored', () async {
      await capture('Comparing two phones out loud');
      await applier.apply(
        result(
          'c1',
          table: const StructuredTable(
            headers: ['Phone', 'Price'],
            rows: [
              ['Pixel', r'$600'],
            ],
          ),
        ),
        requestedSteps: allSteps,
      );
      expect((await read('c1')).structuredTable, isNull);
    });
  });

  group('Brain Dump', () {
    final segments = [
      for (var s = 0.0; s < 30; s += 5)
        TranscriptSegment(text: 'segment at ${s.toInt()}', startSec: s, endSec: s + 5),
    ];
    const topics = BrainDumpTopics(
      topics: [
        BrainDumpTopic(title: 'Groceries', boundarySec: 0),
        BrainDumpTopic(title: 'Work plan', boundarySec: 10),
        BrainDumpTopic(title: 'Gift ideas', boundarySec: 20),
      ],
    );

    Future<MemoryCard> master() async {
      final ref = await media.put(Uint8List.fromList(List.filled(64, 9)), mime: 'audio/webm');
      return capture(
        '',
        attachments: [
          CaptureAttachment(
            media: ref,
            fileName: 'dump.webm',
            kind: Modality.audio,
            durationSec: 30,
          ),
        ],
      );
    }

    Future<List<MemoryCard>> children() async => [
      for (final c in await cards.watchAll().first)
        if (c.brainDumpParentId == 'c1') c,
    ]..sort((a, b) => a.id.compareTo(b.id));

    test('creates one child per topic, each playing its slice of the unmodified master', () async {
      final before = await master();
      final outcome = await applier.apply(
        result('c1', headline: 'A walk and a talk', transcript: segments, brainDump: topics),
        requestedSteps: allSteps,
        brainDump: true,
      );
      expect(outcome!.childCardIds, ['c1_b0', 'c1_b1', 'c1_b2']);

      final kids = await children();
      expect([for (final k in kids) k.headline], ['Groceries', 'Work plan', 'Gift ideas']);
      expect(
        [for (final k in kids) (k.audioSlice!.startSec, k.audioSlice!.endSec)],
        [(0.0, 10.0), (10.0, 20.0), (20.0, 30.0)],
      );
      for (final kid in kids) {
        expect(kid.brainDumpParentId, 'c1');
        expect(kid.modalities, [Modality.audio]);
        expect(kid.digestion.status, DigestionStatus.indexed);
        expect(kid.rawInputs.single.mediaId, before.rawInputs.single.mediaId, reason: 'same audio');
      }
      expect([for (final s in kids[1].transcriptSegments!) s.startSec], [10.0, 15.0]);

      final after = await read('c1');
      expect(after.rawInputs, before.rawInputs, reason: 'the master audio is untouched');
      expect(after.brainDumpParentId, isNull);
      expect(
        await media.read(before.rawInputs.single.mediaId!),
        Uint8List.fromList(List.filled(64, 9)),
      );
    });

    test('applying twice never duplicates the children', () async {
      await master();
      for (var i = 0; i < 2; i++) {
        await applier.apply(
          result('c1', transcript: segments, brainDump: topics),
          requestedSteps: allSteps,
          brainDump: true,
        );
      }
      expect(await children(), hasLength(3));
    });

    test('a capture that is not a Brain Dump makes no children', () async {
      await master();
      await applier.apply(
        result('c1', transcript: segments, brainDump: topics),
        requestedSteps: allSteps,
      );
      expect(await children(), isEmpty);
    });

    test(
      'the onOracle hook runs for every apply, with an empty result when the Oracle was silent',
      () async {
        await master();
        final seen = <(String, OracleResult)>[];
        final hooked = DigestApplier(
          db: db,
          cards: cards,
          onOracle: (card, oracle) async => seen.add((card.id, oracle)),
        );
        const oracle = OracleResult(
          threads: [OracleThread(targetCardId: 'x', explanation: 'why')],
        );
        DigestResult withOracle(OracleResult? o) => DigestResult(
          jobId: 'job1',
          cardId: 'c1',
          status: JobStatus.done,
          steps: {for (final s in allSteps) s: StepStatus.ok},
          oracle: o,
        );
        await hooked.apply(withOracle(null), requestedSteps: allSteps);
        await hooked.apply(withOracle(oracle), requestedSteps: allSteps);
        expect(seen.map((s) => s.$1), ['c1', 'c1']);
        expect(seen.first.$2, const OracleResult());
        expect(seen.last.$2, oracle);
      },
    );

    test('children and the master update land in one transaction', () async {
      await master();
      final failing = DigestApplier(
        db: db,
        cards: cards,
        onOracle: (card, oracle) async => throw StateError('boom'),
      );
      await expectLater(
        failing.apply(
          DigestResult(
            jobId: 'job1',
            cardId: 'c1',
            status: JobStatus.done,
            steps: {for (final s in allSteps) s: StepStatus.ok},
            headline: 'Should not stick',
            transcriptSegments: segments,
            brainDump: topics,
            oracle: const OracleResult(),
          ),
          requestedSteps: allSteps,
          brainDump: true,
        ),
        throwsStateError,
      );
      expect(await children(), isEmpty);
      final card = await read('c1');
      expect(card.digestion.status, DigestionStatus.divining);
      expect(card.headline, isNot('Should not stick'));
    });

    test('children inherit the master expiry so nothing outlives it', () async {
      final ref = await media.put(Uint8List.fromList(List.filled(64, 4)), mime: 'audio/webm');
      await cards.insertCapture(
        CaptureDraft(
          text: 'delete this in 2 hours',
          attachments: [
            CaptureAttachment(
              media: ref,
              fileName: 'd.webm',
              kind: Modality.audio,
              durationSec: 30,
            ),
          ],
        ),
        now: start,
        utcOffset: offset,
        id: 'c1',
      );
      final expiry = (await read('c1')).expiresAt;
      expect(expiry, isNotNull);
      await applier.apply(
        result('c1', transcript: segments, brainDump: topics),
        requestedSteps: allSteps,
        brainDump: true,
      );
      for (final kid in await children()) {
        expect(kid.expiresAt, expiry);
      }
    });
  });

  test('the applier reads the injected clock for the digestion time', () async {
    await capture('Remember to call Maya tomorrow at 8pm');
    final later = DateTime.utc(2026, 11, 24, 21);
    await withClock(
      Clock.fixed(later),
      () => applier.apply(result('c1'), requestedSteps: allSteps),
    );
    expect((await read('c1')).digestion.updatedAt, later);
  });
}
