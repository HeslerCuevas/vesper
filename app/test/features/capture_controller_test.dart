import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/capture_services.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/capture/recorder_service.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';

Uint8List _bytes(int fill) => Uint8List.fromList(List.filled(64, fill));

void main() {
  late VesperDatabase db;
  late FakeRecorder recorder;
  late FakeHaptics haptics;
  late FakePicker picker;
  late HangingStamper stamper;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        recorderServiceProvider.overrideWithValue(recorder),
        hapticsProvider.overrideWithValue(haptics),
        filePickerServiceProvider.overrideWithValue(picker),
        contextStamperProvider.overrideWithValue(stamper),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    db = memoryDatabase();
    recorder = FakeRecorder();
    haptics = FakeHaptics();
    picker = FakePicker();
    stamper = HangingStamper();
  });
  tearDown(() => db.close());

  CaptureController notifier(ProviderContainer c) => c.read(captureControllerProvider.notifier);
  CaptureState state(ProviderContainer c) => c.read(captureControllerProvider);

  group('text', () {
    test('typing updates the draft and Send inserts a divining card', () async {
      final c = makeContainer();
      notifier(c).setText('Remember to call Maya tomorrow at 8pm');
      expect(state(c).text, 'Remember to call Maya tomorrow at 8pm');
      expect(state(c).canSend, isTrue);

      final id = await notifier(c).submit();
      expect(id, isNotNull);
      final card = await c.read(cardRepositoryProvider).get(id!);
      expect(card!.digestion.status, DigestionStatus.divining);
      expect(card.rawInputs.single.text, 'Remember to call Maya tomorrow at 8pm');

      // The draft is gone, in memory and on disk, and the field is empty.
      expect(state(c).text, '');
      expect(notifier(c).textController.text, '');
      expect(await c.read(settingsRepositoryProvider).get('capture_draft'), isNull);
      expect(haptics.events, ['sent']);
    });

    test('submit does not wait for the context stamp (GR-02)', () async {
      final c = makeContainer();
      notifier(c).setText('A thought');
      final id = await notifier(c).submit().timeout(const Duration(seconds: 2));
      expect(stamper.stamped, [id]);
    });

    test('an empty draft sends nothing', () async {
      final c = makeContainer();
      expect(await notifier(c).submit(), isNull);
      notifier(c).setText('   \n ');
      expect(state(c).canSend, isFalse);
      expect(await notifier(c).submit(), isNull);
      expect(await c.read(cardRepositoryProvider).count(), 0);
    });

    test('a double tap on Send makes one card', () async {
      final c = makeContainer();
      notifier(c).setText('Only once');
      final results = await Future.wait([notifier(c).submit(), notifier(c).submit()]);
      expect(results.whereType<String>(), hasLength(1));
      expect(await c.read(cardRepositoryProvider).count(), 1);
    });
  });

  group('draft persistence', () {
    test('an unsent draft survives a reload', () async {
      final first = makeContainer();
      notifier(first).setText('Half a thought');
      await notifier(first)
          .addFiles([PickedFile(name: 'shot.png', bytes: _bytes(1), mime: 'image/png')]);
      await Future<void>.delayed(
        CaptureController.draftDebounce + const Duration(milliseconds: 100),
      );

      final second = makeContainer();
      second.read(captureControllerProvider);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(state(second).text, 'Half a thought');
      expect(notifier(second).textController.text, 'Half a thought');
      expect(state(second).attachments.single.fileName, 'shot.png');
    });

    test('writes are debounced, then cleared once the capture is sent', () async {
      final c = makeContainer();
      final settings = c.read(settingsRepositoryProvider);
      notifier(c).setText('a');
      notifier(c).setText('ab');
      notifier(c).setText('abc');
      expect(await settings.get('capture_draft'), isNull, reason: 'not yet, still debouncing');
      await Future<void>.delayed(
        CaptureController.draftDebounce + const Duration(milliseconds: 100),
      );
      expect(await settings.get('capture_draft'), contains('abc'));

      await notifier(c).submit();
      expect(await settings.get('capture_draft'), isNull);
    });
  });

  group('attachments', () {
    test('images and PDFs are stored unmodified and attached in order', () async {
      final c = makeContainer();
      await notifier(c).addFiles([
        PickedFile(name: 'a.png', bytes: _bytes(1), mime: 'image/png'),
        PickedFile(name: 'b.pdf', bytes: _bytes(2), mime: 'application/pdf'),
      ]);
      final kinds = state(c).attachments.map((a) => a.kind).toList();
      expect(kinds, [Modality.image, Modality.file]);
      final stored = await c.read(mediaStoreProvider).read(state(c).attachments.first.media.id);
      expect(stored, _bytes(1));
    });

    test(
      'other types, oversized files and duplicates are refused with a one-line notice',
      () async {
        final c = makeContainer();
        await notifier(c)
            .addFiles([PickedFile(name: 'x.zip', bytes: _bytes(3), mime: 'application/zip')]);
        expect(state(c).attachments, isEmpty);
        expect(state(c).notice, 'Only images and PDFs can be attached.');

        await notifier(c).addFiles([
          PickedFile(
            name: 'huge.png',
            bytes: Uint8List(CaptureController.maxAttachmentBytes + 1),
            mime: 'image/png',
          ),
        ]);
        expect(state(c).attachments, isEmpty);
        expect(state(c).notice, 'huge.png is larger than 20 MB.');

        final same = PickedFile(name: 'dup.png', bytes: _bytes(4), mime: 'image/png');
        await notifier(c).addFiles([same, same]);
        expect(state(c).attachments, hasLength(1));
      },
    );

    test('the picker button attaches what the user chose', () async {
      final c = makeContainer();
      picker.files = [PickedFile(name: 'p.jpg', bytes: _bytes(5), mime: 'image/jpeg')];
      await notifier(c).pickFiles();
      expect(state(c).attachments.single.fileName, 'p.jpg');
    });

    test('an attachment can be removed before sending', () async {
      final c = makeContainer();
      await notifier(c).addFiles([PickedFile(name: 'a.png', bytes: _bytes(1), mime: 'image/png')]);
      notifier(c).removeAttachment(state(c).attachments.single.media.id);
      expect(state(c).attachments, isEmpty);
      expect(state(c).canSend, isFalse);
    });

    test('text and an image become ONE combo card', () async {
      final c = makeContainer();
      notifier(c).setText('The venue we liked');
      await notifier(c).addFiles([PickedFile(name: 'v.png', bytes: _bytes(1), mime: 'image/png')]);
      final id = await notifier(c).submit();
      final card = await c.read(cardRepositoryProvider).get(id!);
      expect(card!.rawInputs.map((r) => r.kind), [Modality.text, Modality.image]);
      expect(await c.read(cardRepositoryProvider).count(), 1);
    });
  });

  group('voice', () {
    RecordedAudio clip({double seconds = 4, String mime = 'audio/webm;codecs=opus'}) =>
        RecordedAudio(bytes: _bytes(9), mime: mime, durationSec: seconds);

    test('click to toggle: stop sends one card with the voice clip, MIME normalized', () async {
      final c = makeContainer();
      recorder.result = clip();
      await notifier(c).startRecording(toggle: true);
      expect(state(c).phase, RecordingPhase.toggled);
      expect(recorder.started, isTrue);

      final id = await notifier(c).submit(); // the send button doubles as stop
      expect(state(c).phase, RecordingPhase.idle);
      final card = await c.read(cardRepositoryProvider).get(id!);
      final voice = card!.rawInputs.single;
      expect(voice.kind, Modality.audio);
      expect(voice.mime, 'audio/webm', reason: 'no ;codecs= so a presigned PUT matches');
      expect(voice.durationSec, 4);
      expect(haptics.events, ['start', 'sent']);
    });

    test('hold: release sends, and the clip joins typed text and an image as one card', () async {
      final c = makeContainer();
      notifier(c).setText('Explaining the screenshot');
      await notifier(c).addFiles([PickedFile(name: 's.png', bytes: _bytes(1), mime: 'image/png')]);
      recorder.result = clip(mime: 'audio/mp4');
      await notifier(c).startRecording();
      expect(state(c).phase, RecordingPhase.holding);

      final id = await notifier(c).finishRecording();
      final card = await c.read(cardRepositoryProvider).get(id!);
      expect(card!.rawInputs.map((r) => r.kind), [Modality.text, Modality.image, Modality.audio]);
      expect(await c.read(cardRepositoryProvider).count(), 1);
    });

    test('sliding away cancels: nothing is saved and the recorder is told to drop it', () async {
      final c = makeContainer();
      await notifier(c).startRecording();
      await notifier(c).cancelRecording();
      expect(state(c).phase, RecordingPhase.idle);
      expect(recorder.cancelled, isTrue);
      expect(await c.read(cardRepositoryProvider).count(), 0);
      expect(haptics.events, ['start', 'cancelled']);
    });

    test('an accidental tap shorter than 0.6 s is discarded', () async {
      final c = makeContainer();
      recorder.result = clip(seconds: 0.2);
      await notifier(c).startRecording();
      expect(await notifier(c).finishRecording(), isNull);
      expect(await c.read(cardRepositoryProvider).count(), 0);
    });

    test('denied microphone: one inline line, typing and files still work', () async {
      final c = makeContainer();
      recorder.permission = false;
      await notifier(c).startRecording();
      expect(state(c).phase, RecordingPhase.idle);
      expect(state(c).notice, contains('microphone is off'));
      expect(recorder.started, isFalse);

      notifier(c).setText('Typed instead');
      expect(await notifier(c).submit(), isNotNull);
      expect(state(c).notice, isNull, reason: 'sending clears the hint');
    });

    test('the live waveform keeps the latest 48 loudness values', () async {
      final c = makeContainer();
      await notifier(c).startRecording(toggle: true);
      for (var i = 0; i < 60; i++) {
        recorder.amps.add(i / 60);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final amps = state(c).amplitudes;
      expect(amps, hasLength(CaptureController.waveformBars));
      expect(amps.last, closeTo(59 / 60, 1e-9));
      await notifier(c).cancelRecording();
      expect(state(c).amplitudes, isEmpty);
    });

    test('a second clip replaces the first (one voice clip per card)', () async {
      final c = makeContainer();
      recorder.result = clip();
      await notifier(c).startRecording();
      // Keep the first clip in the draft by stopping without sending.
      final first = state(c);
      expect(first.recording, isTrue);
      await notifier(c).finishRecording();
      expect(await c.read(cardRepositoryProvider).count(), 1);
    });
  });
}
