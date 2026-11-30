import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart'
    show Directionality, MediaQuery, MediaQueryData, Text, TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/digest_providers.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/digest_applier.dart';
import 'package:vesper/data/digest/local_digest.dart';
import 'package:vesper/data/digest/outbox_repository.dart';
import 'package:vesper/data/digest/outbox_worker.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/capture/recorder_service.dart';
import 'package:vesper/features/playback/audio_player_service.dart';
import 'package:vesper/features/playback/slice_window.dart';
import 'package:vesper/features/settings/settings_screen.dart';
import 'package:vesper/features/stream/card_text.dart';
import 'package:vesper/features/stream/structured_table_view.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';
import '../support/card_factory.dart';
import '../support/fake_audio_backend.dart';
import '../support/fake_digest_api.dart';

/// Spec 02 tasks 8.2 and 8.3: Brain Dump capture, slice playback over the unmodified
/// master audio, the table grid, and the "Live AI paused" note.

void main() {
  group('SliceWindow', () {
    test('a slice seeks to its start and is past at its end', () {
      final w = SliceWindow.fromSlice(const AudioSlice(startSec: 42, endSec: 75.5));
      expect(w.start, const Duration(seconds: 42));
      expect(w.end, const Duration(milliseconds: 75500));
      expect(w.length, const Duration(milliseconds: 33500));
      expect(w.isPast(const Duration(seconds: 60)), isFalse);
      expect(w.isPast(const Duration(milliseconds: 75490)), isTrue);
      expect(w.isPast(const Duration(seconds: 80)), isTrue);
    });

    test('no slice means the whole recording, which is never past', () {
      final w = SliceWindow.fromSlice(null);
      expect(w, const SliceWindow.whole());
      expect(w.isPast(const Duration(hours: 1)), isFalse);
      expect(w.progress(const Duration(seconds: 5)), 0);
    });

    test('progress runs from 0 to 1 across the window and stays inside it', () {
      final w = SliceWindow.fromSlice(const AudioSlice(startSec: 10, endSec: 20));
      expect(w.progress(const Duration(seconds: 5)), 0);
      expect(w.progress(const Duration(seconds: 15)), closeTo(0.5, 1e-9));
      expect(w.progress(const Duration(seconds: 99)), 1);
    });
  });

  group('capture controller', () {
    late VesperDatabase db;
    late FakeRecorder recorder;

    ProviderContainer makeContainer() {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          recorderServiceProvider.overrideWithValue(recorder),
          hapticsProvider.overrideWithValue(FakeHaptics()),
          contextStamperProvider.overrideWithValue(HangingStamper()),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    setUp(() {
      db = memoryDatabase();
      recorder = FakeRecorder()
        ..result = RecordedAudio(
          bytes: Uint8List.fromList(List.filled(32, 7)),
          mime: 'audio/webm;codecs=opus',
          durationSec: 180,
        );
    });
    tearDown(() => db.close());

    test('a Brain Dump keeps its master audio unmodified and is marked for splitting', () async {
      final c = makeContainer();
      final notifier = c.read(captureControllerProvider.notifier);
      await notifier.startRecording(toggle: true, brainDump: true);
      expect(c.read(captureControllerProvider).brainDump, isTrue);
      expect(c.read(captureControllerProvider).recording, isTrue);

      final id = await notifier.finishRecording();
      expect(id, isNotNull);
      final card = (await c.read(cardRepositoryProvider).get(id!))!;
      expect(card.digestion.status, DigestionStatus.divining);
      final voice = card.rawInputs.single;
      expect(voice.kind, Modality.audio);
      expect(voice.mime, 'audio/webm');
      expect(voice.durationSec, 180);
      // The stored bytes are exactly what the recorder produced.
      expect(await c.read(mediaStoreProvider).read(voice.mediaId!), recorder.result!.bytes);
      expect(await c.read(outboxRepositoryProvider).isBrainDump(id), isTrue);
      expect(c.read(captureControllerProvider).phase, RecordingPhase.idle);
    });

    test('the next ordinary voice note is not a Brain Dump', () async {
      final c = makeContainer();
      final notifier = c.read(captureControllerProvider.notifier);
      await notifier.startRecording(toggle: true, brainDump: true);
      await notifier.finishRecording();

      recorder.result = RecordedAudio(
        bytes: Uint8List.fromList(List.filled(32, 9)),
        mime: 'audio/webm',
        durationSec: 5,
      );
      await notifier.startRecording(toggle: true);
      final id = (await notifier.finishRecording())!;
      expect(await c.read(outboxRepositoryProvider).isBrainDump(id), isFalse);
    });

    test('cancelling a Brain Dump creates no card', () async {
      final c = makeContainer();
      final notifier = c.read(captureControllerProvider.notifier);
      await notifier.startRecording(toggle: true, brainDump: true);
      await notifier.cancelRecording();
      expect(recorder.cancelled, isTrue);
      expect(await c.read(cardRepositoryProvider).count(), 0);
    });

    test('it ends by itself at 10 minutes and still sends', () async {
      expect(CaptureController.maxRecording, const Duration(minutes: 10));
      var now = DateTime.utc(2026, 11, 25, 12);
      await withClock(Clock(() => now), () async {
        final c = makeContainer();
        final notifier = c.read(captureControllerProvider.notifier);
        await notifier.startRecording(toggle: true, brainDump: true);
        now = now.add(const Duration(minutes: 10, seconds: 1));
        // The 100 ms ticker notices, stops the recording and sends it.
        await Future<void>.delayed(const Duration(milliseconds: 400));
        expect(c.read(captureControllerProvider).phase, RecordingPhase.idle);
        expect(await c.read(cardRepositoryProvider).count(), 1);
      });
    });
  });

  group('slice playback', () {
    late VesperDatabase db;
    late FakeAudioBackend backend;
    late ProviderContainer c;
    late MemoryCard master;
    late MemoryCard child;

    MemoryCard audioCard(String id, MediaRef media, {AudioSlice? slice, String? parent}) =>
        makeCard(id, createdAt: DateTime(2026, 11, 25, 9), voice: true).copyWith(
          rawInputs: [
            RawInput(
              id: '${id}_r0',
              kind: Modality.audio,
              order: 0,
              mediaId: media.id,
              mime: media.mime,
              durationSec: 180,
            ),
          ],
          audioSlice: slice,
          brainDumpParentId: parent,
        );

    AudioPlayerService player() => c.read(audioPlayerProvider.notifier);
    PlaybackState state() => c.read(audioPlayerProvider);

    setUp(() async {
      db = memoryDatabase();
      backend = FakeAudioBackend();
      c = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          audioBackendProvider.overrideWithValue(backend),
        ],
      );
      final media = await c
          .read(mediaStoreProvider)
          .put(Uint8List.fromList(List.generate(64, (i) => i)), mime: 'audio/webm');
      master = audioCard('m1', media);
      child = audioCard(
        'm1_b0',
        media,
        slice: const AudioSlice(startSec: 0.05, endSec: 0.2),
        parent: 'm1',
      );
    });
    tearDown(() async {
      c.dispose();
      await db.close();
    });

    test('a child plays its slice of the master as a clip, positions run from zero', () async {
      await player().toggle(child);
      expect(backend.calls, ['load', 'play'], reason: 'the clip starts at zero: no seek');
      expect(backend.loaded!.clipStart, const Duration(milliseconds: 50));
      expect(backend.loaded!.clipEnd, const Duration(milliseconds: 200));
      expect(backend.loaded!.uri.scheme, 'data', reason: 'the stored bytes are played, not a copy');
      expect(state().isPlaying('m1_b0'), isTrue);
      expect(state().length, const Duration(milliseconds: 150));
      expect(
        state().secondsOf('m1_b0'),
        0.05,
        reason: 'on the master timeline it starts at 0.05 s',
      );

      backend.positionsController.add(const Duration(milliseconds: 75));
      await Future<void>.delayed(Duration.zero);
      expect(state().progressOf('m1_b0'), closeTo(0.5, 1e-9));
      expect(state().secondsOf('m1_b0'), closeTo(0.125, 1e-9));

      // The player ends the clip itself; the guard also stops it if a platform reports late.
      backend.positionsController.add(const Duration(milliseconds: 145));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(state().cardId, isNull);
      expect(backend.calls.last, 'stop');
    });

    test('the master is not clipped and stops when the file ends', () async {
      await player().toggle(master);
      expect(backend.loaded!.isClipped, isFalse);
      expect(state().length, const Duration(seconds: 180), reason: 'from the stored duration');
      backend.positionsController.add(const Duration(minutes: 2));
      await Future<void>.delayed(Duration.zero);
      expect(state().isPlaying('m1'), isTrue);
      backend.completedController.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(state().cardId, isNull);
    });

    test('toggle pauses and resumes, and another clip stops the first', () async {
      await player().toggle(master);
      await player().toggle(master);
      expect(state().cardId, 'm1', reason: 'paused, not forgotten');
      expect(state().playing, isFalse);
      expect(backend.calls, ['load', 'play', 'pause']);

      await player().toggle(master);
      expect(state().playing, isTrue);
      expect(backend.calls.last, 'play');
      expect(backend.calls.where((c) => c == 'load'), hasLength(1), reason: 'not loaded again');

      await player().toggle(child);
      expect(state().cardId, 'm1_b0');
      expect(backend.calls, containsAllInOrder(['stop', 'load']));
      await player().stop();
      expect(state().cardId, isNull);
    });

    test('playFrom seeks on the recording timeline, clamped to the part the card plays', () async {
      await player().playFrom(master, 12.5);
      expect(backend.calls, ['load', 'seek:12500', 'play']);
      expect(state().secondsOf('m1'), 12.5);

      // Already loaded: just a seek and a play.
      backend.calls.clear();
      await player().playFrom(master, 40);
      expect(backend.calls, ['seek:40000', 'play']);

      final slice = child.copyWith(audioSlice: const AudioSlice(startSec: 42, endSec: 75));
      await player().stop();
      backend.calls.clear();
      await player().playFrom(slice, 50);
      expect(backend.calls, ['load', 'seek:8000', 'play'], reason: '50 s is 8 s into 42 to 75');
      await player().stop();
      backend.calls.clear();
      await player().playFrom(slice, 3);
      expect(backend.calls, ['load', 'play'], reason: 'before the slice: its start');
      await player().stop();
      backend.calls.clear();
      await player().playFrom(slice, 900);
      expect(backend.calls, ['load', 'seek:32950', 'play'], reason: 'past the end: just inside it');
    });

    test('seekFraction maps a tap to the right second of a slice and of the master', () async {
      final slice = child.copyWith(audioSlice: const AudioSlice(startSec: 42, endSec: 75));
      await player().seekFraction(slice, 0.5);
      expect(backend.calls, ['load', 'seek:16500', 'play']);
      await player().stop();
      backend.calls.clear();
      await player().seekFraction(master, 0.25);
      expect(backend.calls, ['load', 'seek:45000', 'play']);
      await player().stop();
      backend.calls.clear();
      await player().seekFraction(
        makeCard('t', createdAt: DateTime(2026, 11, 25), text: 'hi'),
        0.5,
      );
      expect(backend.calls, isEmpty);
    });

    test('a recording that cannot be played is reported, not thrown', () async {
      backend.failLoad = true;
      await player().toggle(master);
      expect(state().cardId, isNull);
      expect(state().failedCardId, 'm1');
      backend.failLoad = false;
      await player().toggle(master);
      expect(state().isPlaying('m1'), isTrue);
      expect(state().failedCardId, isNull);
    });

    test('openAt opens the card and plays from that second', () async {
      await c.read(cardRepositoryProvider).upsert(master);
      await player().openAt('m1', 20);
      expect(c.read(selectedCardIdProvider), 'm1');
      expect(backend.calls, ['load', 'seek:20000', 'play']);
      await player().openAt('missing', 5);
      expect(c.read(selectedCardIdProvider), 'm1');
    });

    test('a card with no voice does nothing', () async {
      final text = makeCard('t', createdAt: DateTime(2026, 11, 25), text: 'hi');
      await player().toggle(text);
      expect(backend.calls, isEmpty);
    });
  });
  group('card text', () {
    test('a Brain Dump child says which part of the recording it is', () {
      final child = makeCard(
        'c1',
        createdAt: DateTime(2026, 11, 25),
      ).copyWith(brainDumpParentId: 'm1', audioSlice: const AudioSlice(startSec: 42.9, endSec: 75));
      expect(brainDumpSentence(child), 'A part of a Brain Dump, 0:42 to 1:15.');
      expect(brainDumpSentence(makeCard('c2', createdAt: DateTime(2026, 11, 25))), isNull);
    });
  });

  group('structured table', () {
    testWidgets('draws headers, cells and the em dash for unknowns, with no badge', (tester) async {
      await tester.runAsync(loadVesperFonts);
      const table = StructuredTable(
        headers: ['Laptop', 'Price', 'Battery'],
        rows: [
          ['Aero', '1200', unknownTableCell],
          ['Slate', unknownTableCell, '14 hours'],
        ],
      );
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(),
            child: StructuredTableView(table: table),
          ),
        ),
      );
      for (final text in ['Laptop', 'Price', 'Battery', 'Aero', '1200', 'Slate', '14 hours']) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.text(unknownTableCell), findsNWidgets(2));
      expect(find.byType(Text).evaluate().every((e) => (e.widget as Text).data != 'TABLE'), isTrue);
      expect(find.bySemanticsLabel('Comparison table, 2 rows by 3 columns'), findsOneWidget);
    });
  });

  group('Live AI paused note', () {
    testWidgets('is hidden until the quota pause starts, then reads plainly', (tester) async {
      final db = memoryDatabase();
      final media = MediaStore(db);
      final cards = CardRepository(db, media);
      final api = FakeDigestApi()..quota = true;
      final worker = OutboxWorker(
        outbox: OutboxRepository(db),
        cards: cards,
        media: media,
        applier: DigestApplier(db: db, cards: cards),
        local: LocalDigest(cards),
        api: api,
        autoRun: false,
      );
      addTearDown(() async {
        await db.close();
      });
      await tester.runAsync(loadVesperFonts);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            outboxWorkerProvider.overrideWithValue(worker),
          ],
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(data: MediaQueryData(), child: LiveAiPausedNote()),
          ),
        ),
      );
      expect(worker.liveAiPausedUntil, isNull);
      expect(find.text('Live AI paused for today'), findsNothing);

      await tester.runAsync(() async {
        await cards.insertCapture(const CaptureDraft(text: 'Remember to call Maya tomorrow'));
        await worker.runDue();
      });
      await tester.pump();
      expect(worker.liveAiPausedUntil, isNotNull);
      expect(find.text('Live AI paused for today'), findsOneWidget);
    });
  });
}
