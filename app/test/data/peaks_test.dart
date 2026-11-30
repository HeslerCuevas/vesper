import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/media/peaks_service.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/capture/recorder_service.dart';
import 'package:vesper/features/playback/peaks_providers.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';
import '../support/card_factory.dart';
import '../support/test_audio.dart';

/// Spec 03 task 3.1: the peak envelope of every recording, the same on every platform. A
/// live recording downsamples the loudness it collected; a file is read as WAV when it is
/// one, decoded by the browser on the web, and otherwise drawn from a deterministic
/// fallback. It is stored beside the original in `media.peaks` and computed once.
void main() {
  late VesperDatabase db;
  late MediaStore media;

  setUp(() {
    db = memoryDatabase();
    media = MediaStore(db);
  });
  tearDown(() => db.close());

  Uint8List opaque(int n) => Uint8List.fromList(List.generate(n, (i) => (i * 7 + 3) % 256));

  group('MediaStore', () {
    test('keeps peaks beside the original and leaves the original byte for byte', () async {
      final bytes = opaque(40);
      final peaks = Uint8List.fromList([0, 128, 255]);
      final ref = await media.put(bytes, mime: 'audio/webm', durationSec: 3, peaks: peaks);
      expect((await media.audioInfo(ref.id))!.peaks, peaks);
      expect(await media.read(ref.id), bytes);
    });

    test('the same recording put again fills missing peaks but never overwrites them', () async {
      final bytes = opaque(40);
      final first = await media.put(bytes, mime: 'audio/webm');
      expect((await media.audioInfo(first.id))!.peaks, isNull);
      await media.put(bytes, mime: 'audio/webm', peaks: Uint8List.fromList([1, 2, 3]));
      expect((await media.audioInfo(first.id))!.peaks, [1, 2, 3]);
      await media.put(bytes, mime: 'audio/webm', peaks: Uint8List.fromList([9, 9, 9]));
      expect((await media.audioInfo(first.id))!.peaks, [
        1,
        2,
        3,
      ], reason: 'the first envelope stays');
    });

    test('media that is not there has no info', () async {
      expect(await media.audioInfo('m_missing'), isNull);
      expect(await media.localPath('m_missing'), isNull);
    });
  });

  group('PeaksService', () {
    test('reads a PCM WAV directly, stores the result and does not read it again', () async {
      final ref = await media.put(burstWav(), mime: 'audio/wav', durationSec: 0.5);
      var decodes = 0;
      final service = PeaksService(
        media,
        decoder: (bytes, mime) async {
          decodes++;
          return null;
        },
      );
      final peaks = (await service.peaksFor(ref.id))!;
      expect(peaks, hasLength(400));
      expect(peaks.indexOf(255) / 400, closeTo(0.5, 0.02));
      expect((await media.audioInfo(ref.id))!.peaks, peaks, reason: 'stored');
      expect(decodes, 1);

      expect(await service.peaksFor(ref.id), peaks);
      expect(decodes, 1, reason: 'the stored envelope is used, nothing is decoded again');
    });

    test('the browser decoder wins when there is one, and a failing decoder falls back', () async {
      final ref = await media.put(burstWav(), mime: 'audio/wav');
      final decoded = Uint8List.fromList([10, 20, 30]);
      expect(await PeaksService(media, decoder: (_, _) async => decoded).peaksFor(ref.id), decoded);

      final other = await media.put(burstWav(burstAt: 0.1), mime: 'audio/wav');
      final peaks = await PeaksService(
        media,
        decoder: (_, _) async => throw StateError('no audio context'),
      ).peaksFor(other.id);
      expect(peaks, hasLength(400), reason: 'fell back to reading the WAV');
    });

    test(
      'audio nothing can decode gets the deterministic fallback, the same on every run',
      () async {
        final ref = await media.put(opaque(500), mime: 'audio/webm', durationSec: 30);
        final service = PeaksService(media, decoder: (_, _) async => null);
        final peaks = (await service.peaksFor(ref.id))!;
        expect(peaks, PeakEnvelope.fallback(ref.id, durationSec: 30));
        expect(peaks.reduce((a, b) => a > b ? a : b), 255);

        // A second vault with the same bytes draws the same waveform.
        final db2 = memoryDatabase();
        addTearDown(db2.close);
        final media2 = MediaStore(db2);
        final ref2 = await media2.put(opaque(500), mime: 'audio/webm', durationSec: 30);
        expect(ref2.id, ref.id);
        expect(await PeaksService(media2, decoder: (_, _) async => null).peaksFor(ref2.id), peaks);
      },
    );

    test('a recording with no media gives nothing', () async {
      expect(await PeaksService(media).peaksFor('m_missing'), isNull);
    });
  });

  group('the envelope a card draws', () {
    ProviderContainer make() {
      final c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
      addTearDown(c.dispose);
      return c;
    }

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 150));

    test('a Brain Dump child draws only its slice of the master envelope', () async {
      final ref = await media.put(burstWav(), mime: 'audio/wav', durationSec: 100);
      RawInput voice(String id) => RawInput(
        id: '${id}_r0',
        kind: Modality.audio,
        order: 0,
        mediaId: ref.id,
        mime: 'audio/wav',
        durationSec: 100,
      );
      final repo = CardRepository(db, media);
      await repo.upsert(
        makeCard(
          'm',
          createdAt: DateTime(2026, 11, 25),
          voice: true,
        ).copyWith(rawInputs: [voice('m')]),
      );
      await repo.upsert(
        makeCard('m_b0', createdAt: DateTime(2026, 11, 25), voice: true).copyWith(
          rawInputs: [voice('m_b0')],
          brainDumpParentId: 'm',
          audioSlice: const AudioSlice(startSec: 40, endSec: 60),
        ),
      );
      final c = make();
      final sub = c.listen(cardPeaksProvider('m'), (_, _) {});
      final subChild = c.listen(cardPeaksProvider('m_b0'), (_, _) {});
      addTearDown(sub.close);
      addTearDown(subChild.close);
      await c.read(allCardsProvider.future);
      await settle();
      await settle();

      final whole = c.read(cardPeaksProvider('m'));
      final part = c.read(cardPeaksProvider('m_b0'));
      expect(whole, hasLength(400));
      expect(part, hasLength(80), reason: '20 of 100 seconds is a fifth of the envelope');
      // The burst is at the middle of the recording, which is inside 40 s to 60 s.
      expect(part.reduce((a, b) => a > b ? a : b), 1);
      expect(part.indexOf(1.0) / part.length, closeTo(0.5, 0.1));
    });

    test('a card without a stored original draws the resting line', () async {
      await CardRepository(db, media).upsert(
        makeCard('v', createdAt: DateTime(2026, 11, 25), voice: true).copyWith(
          rawInputs: const [
            RawInput(
              id: 'v_r0',
              kind: Modality.audio,
              order: 0,
              mime: 'audio/webm',
              durationSec: 5,
            ),
          ],
        ),
      );
      final c = make();
      final sub = c.listen(cardPeaksProvider('v'), (_, _) {});
      addTearDown(sub.close);
      await c.read(allCardsProvider.future);
      await settle();
      expect(c.read(cardPeaksProvider('v')), restingPeaks);
      expect(c.read(cardPeaksProvider('no-such-card')), restingPeaks);
    });
  });

  group('a live recording', () {
    late FakeRecorder recorder;

    ProviderContainer make() {
      final c = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          recorderServiceProvider.overrideWithValue(recorder),
          hapticsProvider.overrideWithValue(FakeHaptics()),
          contextStamperProvider.overrideWithValue(HangingStamper()),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    setUp(() => recorder = FakeRecorder());

    RecordedAudio clip(int fill) => RecordedAudio(
      bytes: Uint8List.fromList(List.filled(64, fill)),
      mime: 'audio/webm',
      durationSec: 12,
    );

    Future<void> pump(List<double> amplitudes) async {
      amplitudes.forEach(recorder.amps.add);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    test('stores the loudness collected while recording as about 400 peaks', () async {
      final c = make();
      final notifier = c.read(captureControllerProvider.notifier);
      recorder.result = clip(1);
      await notifier.startRecording(toggle: true);
      // Far more samples than the live bars keep (48): all of them count.
      final samples = [for (var i = 0; i < 1500; i++) ((i % 50) + 1) / 60];
      await pump(samples);
      final id = (await notifier.finishRecording())!;

      final card = (await c.read(cardRepositoryProvider).get(id))!;
      final stored = (await media.audioInfo(card.rawInputs.single.mediaId!))!.peaks!;
      expect(stored, PeakEnvelope.fromAmplitudes(samples));
      expect(stored, hasLength(400));
      expect(stored.reduce((a, b) => a > b ? a : b), 255);
    });

    test(
      'the next recording starts with a clean slate, and a cancelled one leaves nothing',
      () async {
        final c = make();
        final notifier = c.read(captureControllerProvider.notifier);

        await notifier.startRecording(toggle: true);
        await pump(List.filled(100, 1.0));
        await notifier.cancelRecording();

        recorder.result = clip(2);
        await notifier.startRecording(toggle: true);
        final quiet = [for (var i = 0; i < 90; i++) 0.1 + (i % 3) / 100];
        await pump(quiet);
        final id = (await notifier.finishRecording())!;
        final card = (await c.read(cardRepositoryProvider).get(id))!;
        final stored = (await media.audioInfo(card.rawInputs.single.mediaId!))!.peaks!;
        expect(
          stored,
          PeakEnvelope.fromAmplitudes(quiet),
          reason: 'nothing from the cancelled one',
        );
        expect(stored, hasLength(90), reason: 'a short recording keeps one peak per sample');
      },
    );

    test('a recorder that reports no loudness leaves the peaks to be read from the file', () async {
      final c = make();
      final notifier = c.read(captureControllerProvider.notifier);
      recorder.result = clip(3);
      await notifier.startRecording(toggle: true);
      final id = (await notifier.finishRecording())!;
      final card = (await c.read(cardRepositoryProvider).get(id))!;
      expect((await media.audioInfo(card.rawInputs.single.mediaId!))!.peaks, isNull);
    });
  });
}
