import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/digest_api.dart';
import 'package:vesper/data/digest/digest_applier.dart';
import 'package:vesper/data/digest/local_digest.dart';
import 'package:vesper/data/digest/outbox_repository.dart';
import 'package:vesper/data/digest/outbox_worker.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/card_factory.dart';
import '../support/fake_digest_api.dart';

/// Worker tests run on a fake clock and a fake API: no timers, no network. The worker is a
/// persisted state machine, so a test moves time by assigning [now] and calls `runDue`.
void main() {
  late VesperDatabase db;
  late MediaStore media;
  late CardRepository cards;
  late OutboxRepository outbox;
  late FakeDigestApi api;
  late OutboxWorker worker;

  // Tuesday 2026-11-24 16:10 at UTC-04:00.
  final start = DateTime.utc(2026, 11, 24, 20, 10);
  const offset = Duration(hours: -4);
  var now = start;

  OutboxWorker makeWorker({DigestApi? withApi, bool noApi = false, OutboxConfig? config}) =>
      OutboxWorker(
        outbox: outbox,
        cards: cards,
        media: media,
        applier: DigestApplier(db: db, cards: cards),
        local: LocalDigest(cards),
        api: noApi ? null : (withApi ?? api),
        autoRun: false,
        random: Random(7),
        config: config ?? const OutboxConfig(),
      );

  setUp(() {
    now = start;
    db = VesperDatabase(NativeDatabase.memory());
    media = MediaStore(db);
    cards = CardRepository(db, media);
    outbox = OutboxRepository(db);
    api = FakeDigestApi();
    worker = makeWorker();
  });
  tearDown(() async {
    worker.dispose();
    await db.close();
  });

  /// Runs [body] with the fake clock installed.
  Future<void> timed(Future<void> Function() body) => withClock(Clock(() => now), body);

  Future<MemoryCard> capture(
    String text, {
    String id = 'c1',
    List<CaptureAttachment> attachments = const [],
    bool brainDump = false,
  }) => cards.insertCapture(
    CaptureDraft(text: text, attachments: attachments, brainDump: brainDump),
    now: now,
    utcOffset: offset,
    id: id,
  );

  Future<CaptureAttachment> voice({
    double seconds = 42.5,
    int fill = 7,
    String mime = 'audio/webm;codecs=opus',
  }) async => CaptureAttachment(
    media: await media.put(Uint8List.fromList(List.filled(64, fill)), mime: mime),
    fileName: 'voice.webm',
    kind: Modality.audio,
    durationSec: seconds,
  );

  Future<CaptureAttachment> picture({int fill = 3}) async => CaptureAttachment(
    media: await media.put(Uint8List.fromList(List.filled(64, fill)), mime: 'image/png'),
    fileName: 'shot.png',
    kind: Modality.image,
  );

  Future<OutboxJob> job([String cardId = 'c1']) async => (await outbox.forCard(cardId))!;

  /// Moves time to when the card's job is next due and runs it.
  Future<void> nextPass([String cardId = 'c1']) async {
    now = (await job(cardId)).nextAt;
    await worker.runDue();
  }

  /// Runs the job again and again until the card leaves Divining... (a local digest).
  Future<void> untilLocal([String cardId = 'c1']) async {
    var guard = 0;
    while ((await cards.get(cardId))!.digestion.status == DigestionStatus.divining &&
        guard++ < 20) {
      await nextPass(cardId);
    }
  }

  group('happy path', () {
    test(
      'submits, polls on the schedule and applies the crew result',
      () => timed(() async {
        const text = 'Remember to call Maya tomorrow at 8pm';
        final before = await capture(text);

        expect(await worker.runDue(), 1);
        final submitted = await job();
        expect(submitted.remoteJobId, 'job1');
        expect(submitted.state, OutboxState.queued);
        expect(
          submitted.nextAt,
          now.add(const Duration(seconds: 1)),
          reason: 'first poll after 1 s',
        );
        expect(api.started.single.text, text);
        expect(api.started.single.contentHash, submitted.contentHash);
        expect(api.started.single.utcOffsetMinutes, -240);
        expect(api.started.single.steps, [
          DigestStep.archivist,
          DigestStep.chronomancer,
          DigestStep.oracle,
          DigestStep.embed,
        ]);

        // Not due yet: nothing happens.
        expect(await worker.runDue(), 0);

        now = now.add(const Duration(seconds: 1));
        expect(await worker.runDue(), 1);

        final card = (await cards.get('c1'))!;
        expect(card.digestion.status, DigestionStatus.indexed);
        expect(card.digestion.mode, DigestionMode.remote);
        expect(card.digestion.failedSteps, isEmpty);
        expect(card.headline, 'A tidy headline');
        expect(card.summary, 'A short summary.');
        expect(card.topicTags, ['alpha', 'beta']);
        expect(card.rawInputs, before.rawInputs, reason: 'raw inputs are never touched (GR-04)');
        expect((await cards.embeddingFor('c1'))!.vector, [0.0, 1.0, 0.0, 0.0]);
        expect((await job()).state, OutboxState.done);
      }),
    );

    test(
      'keeps polling at 1 s, 2 s, 3 s and then every 5 s while the job runs',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        api.onPoll = (r, n) =>
            DigestResult(jobId: 'job1', cardId: r.cardId, status: JobStatus.running);
        await worker.runDue();

        final waits = <int>[];
        for (var i = 0; i < 5; i++) {
          final due = (await job()).nextAt;
          waits.add(due.difference(now).inSeconds);
          now = due;
          await worker.runDue();
        }
        expect(waits, [1, 2, 3, 5, 5]);
        expect((await cards.get('c1'))!.digestion.status, DigestionStatus.divining);
      }),
    );

    test(
      'does nothing for a card that no longer exists',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        await db.delete(db.cards).go(); // cascades to the job
        expect(await worker.runDue(), 0);
      }),
    );
  });

  group('uploads', () {
    test(
      'a voice clip is uploaded with the normalized MIME and the request carries its key',
      () => timed(() async {
        await capture('', attachments: [await voice(seconds: 42.5)], brainDump: true);
        await worker.runDue();

        expect(
          api.presigned.single.mime,
          'audio/webm',
          reason: 'no ;codecs= in the presigned type',
        );
        expect(api.presigned.single.kind, MediaKind.audio);
        expect(api.presigned.single.sizeBytes, 64);
        expect(api.puts.single.length, 64);
        expect(api.puts.single.ticket.headers, {'Content-Type': 'audio/webm'});

        final request = api.started.single;
        expect(request.audio!.key, api.puts.single.ticket.key);
        expect(request.audio!.durationSec, 42.5);
        expect(request.audio!.brainDump, isTrue);
        expect(request.text, isNull);
        expect(request.steps, contains(DigestStep.medium));
      }),
    );

    test(
      'an image is uploaded as a media key',
      () => timed(() async {
        await capture('A screenshot of the plan', attachments: [await picture()]);
        await worker.runDue();
        expect(api.presigned.single.kind, MediaKind.image);
        expect(api.presigned.single.mime, 'image/png');
        expect(api.started.single.mediaKeys.single.key, api.puts.single.ticket.key);
        expect(api.started.single.mediaKeys.single.mime, 'image/png');
        expect(api.started.single.steps, contains(DigestStep.seer));
      }),
    );

    test(
      'media already uploaded is not uploaded again on a retry',
      () => timed(() async {
        api.failStarts = 1;
        await capture('A screenshot of the plan', attachments: [await picture()]);
        await worker.runDue();
        expect(api.started, isEmpty);
        expect(api.puts, hasLength(1));

        await nextPass();
        expect(api.started, hasLength(1));
        expect(api.presigned, hasLength(1));
        expect(api.puts, hasLength(1));
      }),
    );
  });

  group('neighbors and the empty-text guard', () {
    test(
      'a voice-only capture never calls /v1/embed and sends no neighbors',
      () => timed(() async {
        await capture('', attachments: [await voice()]);
        await worker.runDue();
        expect(api.calls, isNot(contains('embed')));
        expect(api.embedTexts, isEmpty);
        expect(api.started.single.neighbors, isEmpty);
      }),
    );

    test(
      'an image-only capture never calls /v1/embed',
      () => timed(() async {
        await capture('', attachments: [await picture()]);
        await worker.runDue();
        expect(api.calls, isNot(contains('embed')));
        expect(api.started.single.neighbors, isEmpty);
      }),
    );

    test(
      'text under 10 characters skips the lookup',
      () => timed(() async {
        await capture('call mom', attachments: [await picture()]);
        await worker.runDue();
        expect(api.calls, isNot(contains('embed')));
        expect(api.started.single.neighbors, isEmpty);
      }),
    );

    test(
      'whitespace-only text is the same as no text',
      () => timed(() async {
        await capture('   \n  ', attachments: [await picture()]);
        await worker.runDue();
        expect(api.calls, isNot(contains('embed')));
      }),
    );

    test(
      'enough text embeds the trimmed text and sends the 5 nearest local cards',
      () => timed(() async {
        for (final (id, vector) in [
          ('n1', [1.0, 0.0, 0.0, 0.0]),
          ('n2', [0.6, 0.8, 0.0, 0.0]),
          ('n3', [0.0, 1.0, 0.0, 0.0]), // orthogonal: not a neighbor
          ('n4', [0.2, 0.0, 0.9, 0.0]),
        ]) {
          final card = makeCard(
            id,
            createdAt: start.subtract(const Duration(days: 2)),
            headline: 'Card $id',
            text: 'text of $id',
          );
          await cards.upsert(
            card.copyWith(
              embedding: Embedding(model: FakeDigestApi.embedModel, dims: 4, vector: vector),
            ),
          );
        }
        // A card embedded by another model is not comparable.
        await cards.upsert(
          makeCard('hash1', createdAt: start, headline: 'Hashed', text: 'hashed').copyWith(
            embedding: const Embedding(model: HashEmbedding.model, dims: 4, vector: [1, 0, 0, 0]),
          ),
        );

        await capture('  Mango smoothie recipe from the market  ');
        await worker.runDue();

        expect(api.embedTexts, ['Mango smoothie recipe from the market']);
        final neighbors = api.started.single.neighbors;
        expect([for (final n in neighbors) n.id], ['n1', 'n2', 'n4']);
        expect(neighbors.first.headline, 'Card n1');
      }),
    );

    test(
      'a failing lookup never blocks the digestion',
      () => timed(() async {
        api.failEmbeds = 1;
        await capture('Mango smoothie recipe from the market');
        await worker.runDue();
        expect(api.started.single.neighbors, isEmpty);
        expect((await job()).remoteJobId, isNotNull);
      }),
    );
  });

  group('offline, flaky and quota', () {
    test(
      'backs off exponentially with jitter, then digests locally once and keeps the job',
      () => timed(() async {
        api.offline = true;
        await capture('Remember to call Maya tomorrow at 8pm');

        final delays = <Duration>[];
        var guard = 0;
        while ((await cards.get('c1'))!.digestion.status == DigestionStatus.divining &&
            guard++ < 20) {
          await worker.runDue();
          if ((await cards.get('c1'))!.digestion.status == DigestionStatus.divining) {
            final j = await job();
            delays.add(j.nextAt.difference(now));
            now = j.nextAt;
          }
        }

        // 2 s, 4 s, 8 s, 16 s, each within +-20%.
        expect(delays, hasLength(4));
        for (final (i, base) in [2, 4, 8, 16].indexed) {
          expect(
            delays[i].inMilliseconds,
            inInclusiveRange(base * 800, base * 1200),
            reason: 'retry $i',
          );
        }
        final elapsed = now.difference(start);
        expect(elapsed, greaterThan(const Duration(seconds: 20)));

        final card = (await cards.get('c1'))!;
        expect(card.digestion.status, DigestionStatus.indexed, reason: 'it left Divining...');
        expect(card.digestion.mode, DigestionMode.local);
        expect(card.digestion.failedSteps, (await job()).steps, reason: 'retry icon is available');
        expect(
          card.headline,
          'Remember to call Maya tomorrow at 8pm',
          reason: 'the Scribe headline stays',
        );

        final parked = await job();
        expect(parked.state, OutboxState.queued, reason: 'the job stays for a re-divine');
        expect(parked.remoteJobId, isNull);
        expect(parked.nextAt.difference(now), greaterThan(const Duration(minutes: 10)));
      }),
    );

    test(
      're-divines a local card when the backend comes back',
      () => timed(() async {
        api.offline = true;
        await capture('Remember to call Maya tomorrow at 8pm');
        await untilLocal();
        expect((await cards.get('c1'))!.digestion.mode, DigestionMode.local);

        api.offline = false;
        await outbox.makeDueNow();
        await worker.runDue(); // submit
        await nextPass(); // poll

        final card = (await cards.get('c1'))!;
        expect(card.digestion.mode, DigestionMode.remote);
        expect(card.digestion.failedSteps, isEmpty);
        expect(card.headline, 'A tidy headline');
      }),
    );

    test(
      'a flaky backend is retried and never falls back while it recovers in time',
      () => timed(() async {
        api.failStarts = 2;
        await capture('Remember to call Maya tomorrow at 8pm');

        await worker.runDue();
        var j = await job();
        expect(j.attempt, 1);
        expect(j.nextAt.difference(now).inMilliseconds, inInclusiveRange(1600, 2400));

        await nextPass();
        j = await job();
        expect(j.attempt, 2);
        expect(j.nextAt.difference(now).inMilliseconds, inInclusiveRange(3200, 4800));

        await nextPass();
        j = await job();
        expect(j.remoteJobId, 'job1');
        expect(j.attempt, 0, reason: 'a success resets the failure count');
        expect((await cards.get('c1'))!.digestion.status, DigestionStatus.divining);
      }),
    );

    test(
      'no API URL digests locally with no retry icon and keeps the job',
      () => timed(() async {
        worker = makeWorker(noApi: true);
        await capture('Remember to call Maya tomorrow at 8pm');
        await worker.runDue();

        final card = (await cards.get('c1'))!;
        expect(card.digestion.status, DigestionStatus.indexed);
        expect(card.digestion.mode, DigestionMode.local);
        expect(card.digestion.failedSteps, isEmpty, reason: 'offline by design is not a failure');
        final j = await job();
        expect(j.state, OutboxState.queued);
        expect(j.nextAt.isAfter(now), isTrue);
      }),
    );

    test(
      'a build that later gains an API URL re-divines the local card',
      () => timed(() async {
        worker = makeWorker(noApi: true);
        await capture('Remember to call Maya tomorrow at 8pm');
        await worker.runDue();

        worker = makeWorker(); // the next launch has a URL
        await worker.outbox.resumeInterrupted();
        await worker.outbox.makeDueNow();
        await worker.runDue();
        await nextPass();

        expect((await cards.get('c1'))!.digestion.mode, DigestionMode.remote);
      }),
    );

    test(
      'quota_exhausted digests locally, pauses live AI and spares the backend',
      () => timed(() async {
        api.quota = true;
        await capture('Remember to call Maya tomorrow at 8pm');
        await worker.runDue();

        var card = (await cards.get('c1'))!;
        expect(card.digestion.mode, DigestionMode.local);
        expect(card.digestion.failedSteps, (await job()).steps);
        expect((await job()).nextAt, now.add(const Duration(hours: 1)));
        expect(worker.liveAiPausedUntil, now.add(const Duration(hours: 1)));

        final callsBefore = api.calls.length;
        await capture('Buy oat milk and bread', id: 'c2');
        await worker.runDue();
        card = (await cards.get('c2'))!;
        expect(card.digestion.mode, DigestionMode.local);
        expect(api.calls.length, callsBefore, reason: 'no call while paused');
      }),
    );

    test(
      'a request the backend rejects is digested locally and not retried',
      () => timed(() async {
        api.invalid = true;
        await capture('Remember to call Maya tomorrow at 8pm');
        await worker.runDue();
        expect((await cards.get('c1'))!.digestion.mode, DigestionMode.local);
        expect((await job()).state, OutboxState.failed);
        expect(await worker.runDue(), 0);
      }),
    );

    test(
      'a remote job that expired is started again right away',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        await worker.runDue();
        // The server forgot the job: a poll answers 404.
        final fresh = FakeDigestApi();
        worker = makeWorker(withApi: fresh);
        await nextPass();
        expect((await job()).remoteJobId, isNull);
        expect((await job()).nextAt, now);
        await worker.runDue();
        expect((await job()).remoteJobId, 'job1');
        expect(fresh.started, hasLength(1));
      }),
    );

    test(
      'a job that never finishes is restarted under a fresh idempotency key',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        api.onPoll = (r, n) =>
            DigestResult(jobId: 'job1', cardId: r.cardId, status: JobStatus.running);
        await worker.runDue();
        final original = (await job()).contentHash;

        var guard = 0;
        while ((await job()).remoteJobId != null && guard++ < 100) {
          await nextPass();
        }
        expect(now.difference(start), greaterThanOrEqualTo(const Duration(minutes: 3)));
        final retried = await job();
        expect(retried.remoteJobId, isNull);
        expect(retried.contentHash, isNot(original));
        expect(retried.attempt, 1);
      }),
    );

    test(
      'a server-side failed job starts over',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        api.onPoll = (r, n) => DigestResult(
          jobId: 'job1',
          cardId: r.cardId,
          status: JobStatus.failed,
          error: const DigestError(code: DigestErrorCode.upstreamUnavailable, message: 'Bedrock'),
        );
        await worker.runDue();
        await nextPass();
        final j = await job();
        expect(j.remoteJobId, isNull);
        expect(j.attempt, 1);
        expect((await cards.get('c1'))!.digestion.status, DigestionStatus.divining);
      }),
    );
  });

  group('partial failure and the retry icon', () {
    Future<void> digestWithSeerFailure() async {
      await capture('Notes from the planning meeting', attachments: [await picture()]);
      api.onPoll = (r, n) =>
          FakeDigestApi.doneResult(r, overrides: {DigestStep.seer: StepStatus.failed});
      await worker.runDue();
      await nextPass();
    }

    test(
      'a failed step keeps every successful output and is listed',
      () => timed(() async {
        await digestWithSeerFailure();
        final card = (await cards.get('c1'))!;
        expect(card.digestion.status, DigestionStatus.indexed);
        expect(card.digestion.mode, DigestionMode.remote);
        expect(card.digestion.failedSteps, [DigestStep.seer]);
        expect(card.headline, 'A tidy headline');
        expect(card.rawInputs, hasLength(2));
      }),
    );

    test(
      'retry re-queues only the failed steps, under a new key, without re-uploading',
      () => timed(() async {
        await digestWithSeerFailure();
        final before = await job();

        expect(await worker.retryFailed('c1'), isTrue);
        var card = (await cards.get('c1'))!;
        expect(card.digestion.status, DigestionStatus.divining, reason: 'quiet Divining... again');
        expect(card.headline, 'A tidy headline', reason: 'the crew fields stay on screen');

        final queued = await job();
        expect(queued.steps, [DigestStep.seer]);
        expect(queued.remoteJobId, isNull);
        expect(queued.attempt, 0);
        expect(queued.contentHash, isNot(before.contentHash));

        api.onPoll = null;
        await worker.runDue();
        expect(api.started.last.steps, [DigestStep.seer]);
        expect(api.presigned, hasLength(1), reason: 'the image is already up');
        await nextPass();

        card = (await cards.get('c1'))!;
        expect(card.digestion.status, DigestionStatus.indexed);
        expect(card.digestion.failedSteps, isEmpty);
      }),
    );

    test(
      'retry does nothing for a card with no failed steps',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        await worker.runDue();
        await nextPass();
        expect(await worker.retryFailed('c1'), isFalse);
      }),
    );

    test(
      'a retry that fails again keeps the crew card and brings the icon back',
      () => timed(() async {
        await digestWithSeerFailure();
        await worker.retryFailed('c1');
        api.offline = true;
        await untilLocal();
        final card = (await cards.get('c1'))!;
        expect(card.digestion.status, DigestionStatus.indexed);
        expect(card.digestion.mode, DigestionMode.remote, reason: 'still the crew\'s card');
        expect(card.digestion.failedSteps, [DigestStep.seer]);
        expect(card.headline, 'A tidy headline');
      }),
    );
  });

  group('restart and concurrency', () {
    test(
      'a job interrupted mid-run resumes by polling its remote job, not by submitting again',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        await worker.runDue();
        await outbox.markRunning((await job()).id); // the app died here

        worker = makeWorker(); // a new process
        expect(await outbox.resumeInterrupted(), 1);
        await outbox.makeDueNow();
        expect(await worker.runDue(), 1);

        expect(api.started, hasLength(1), reason: 'no second remote job');
        expect((await cards.get('c1'))!.digestion.status, DigestionStatus.indexed);
      }),
    );

    test(
      'a job whose submit never finished starts clean after a restart',
      () => timed(() async {
        await capture('Remember to call Maya tomorrow at 8pm');
        await outbox.markRunning((await job()).id);
        worker = makeWorker();
        await outbox.resumeInterrupted();
        await worker.runDue();
        expect((await job()).remoteJobId, 'job1');
      }),
    );

    test(
      'at most two cards digest at once',
      () => timed(() async {
        api.slowStarts = true;
        for (var i = 1; i <= 5; i++) {
          await capture('Remember to call Maya tomorrow at 8pm', id: 'c$i');
        }
        expect(await worker.runDue(), 5);
        expect(api.maxInFlight, 2);
        expect(api.started, hasLength(5));
      }),
    );
  });

  group('backoff', () {
    test('is min(5 min, 2 s * 2^n) within +-20%', () {
      for (var n = 0; n < 14; n++) {
        final expected = min(300000, 2000 * pow(2, n).toInt());
        for (var i = 0; i < 100; i++) {
          final ms = worker.backoff(n).inMilliseconds;
          expect(
            ms,
            inInclusiveRange((expected * 0.8).floor(), (expected * 1.2).ceil()),
            reason: 'n=$n',
          );
        }
      }
    });

    test('never grows past 6 minutes', () {
      expect(worker.backoff(200), lessThanOrEqualTo(const Duration(minutes: 6)));
    });
  });
}
