import 'dart:io';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/capture_services.dart';
import 'package:vesper/features/capture/capture_widgets.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';
import '../support/card_factory.dart';

/// Spec 02 stage 1 evidence: the capture bar (1280x720) and the phone dock (390x844)
/// idle, with a draft, while recording, and a card that is still "Divining...".
/// Skipped unless `VESPER_EVIDENCE_DIR` names an output directory:
///
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase2-stage1 flutter test test/evidence/phase2_stage1_test.dart
void main() {
  final out = Platform.environment['VESPER_EVIDENCE_DIR'];
  final start = DateTime(2025, 11, 19, 21, 30);

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  for (final screen in [TestScreen.laptop, TestScreen.phone]) {
    final surface = screen == TestScreen.phone ? 'dock' : 'bar';
    testWidgets('capture $surface evidence at ${screen.label}', skip: out == null, (tester) async {
      debugDefaultTargetPlatformOverride = screen == TestScreen.phone
          ? TargetPlatform.android
          : TargetPlatform.windows;
      var current = start;
      try {
        await withClock(Clock(() => current), () async {
          final db = memoryDatabase();
          final repo = CardRepository(db, MediaStore(db));
          await tester.runAsync(
            () => storeAll(repo, [
              makeCard(
                'rain',
                createdAt: DateTime(2025, 11, 19, 20, 12),
                headline: 'The room after rain',
                text:
                    'The whole apartment felt rinsed clean. I opened the window and listened '
                    'to the gutters for a while.',
              ),
              makeCard(
                'begin',
                createdAt: DateTime(2025, 11, 19, 7, 40),
                headline: 'A softer way to begin',
                text:
                    'Start with one page before opening the day. Keep the first thought '
                    'unedited.',
              ),
              makeCard(
                'voice',
                createdAt: DateTime(2025, 11, 19, 6, 18),
                headline: 'Voice note',
                text:
                    'A short recording from the walk home, with the last light between the '
                    'trees.',
                voice: true,
              ),
            ]),
          );
          final cache = ShaderCache();
          addTearDown(cache.dispose);
          await tester.runAsync(() => cache.preload(VesperShaders.mist));
          final recorder = FakeRecorder();
          final bridge = FakeBridge();
          final key = GlobalKey();
          await pumpVesper(
            tester,
            screen: screen,
            database: db,
            captureKey: key,
            overrides: [
              shaderCacheProvider.overrideWithValue(cache),
              recorderServiceProvider.overrideWithValue(recorder),
              hapticsProvider.overrideWithValue(FakeHaptics()),
              webInputBridgeProvider.overrideWithValue(bridge),
              contextStamperProvider.overrideWithValue(HangingStamper()),
            ],
          );
          final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
          final controller = container.read(captureControllerProvider.notifier);
          final field = find.descendant(
            of: find.byType(CaptureField),
            matching: find.byType(EditableText),
          );

          // 1. Idle.
          await shoot(tester, key, '$surface-idle-${screen.label}');

          // 2. A draft: text plus two attachments.
          await tester.enterText(
            field,
            'Remember to call Maya tomorrow at 8pm about the venue, and keep these two '
            'photos with it.',
          );
          bridge.onFiles!([
            PickedFile(
              name: 'venue-front.png',
              bytes: Uint8List.fromList([1, 2, 3]),
              mime: 'image/png',
            ),
            PickedFile(
              name: 'floorplan.pdf',
              bytes: Uint8List.fromList([4, 5, 6]),
              mime: 'application/pdf',
            ),
          ]);
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
          await shoot(tester, key, '$surface-draft-${screen.label}');

          // 3. Recording, seven seconds in, with a speech-like waveform.
          controller.setText('');
          for (final a in container.read(captureControllerProvider).attachments) {
            controller.removeAttachment(a.media.id);
          }
          await tester.runAsync(() async {
            await controller.startRecording(toggle: screen != TestScreen.phone);
          });
          for (var i = 0; i < 70; i++) {
            final envelope = (i % 17) / 17;
            recorder.amps.add(
              (0.15 + 0.7 * (envelope * (1 - envelope) * 4) * ((i * 7) % 5 + 3) / 7).clamp(
                0.05,
                1.0,
              ),
            );
          }
          current = current.add(const Duration(seconds: 7));
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
          await tester.pump(const Duration(milliseconds: 200));
          await shoot(tester, key, '$surface-recording-${screen.label}');
          await tester.runAsync(controller.cancelRecording);
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(milliseconds: 300));

          // 4. A capture that is still being digested.
          await tester.enterText(
            field,
            'Compare the two apartments near the park before Friday. Ask Carlos about the '
            'pricing page layout idea.',
          );
          final submitted = controller.submit();
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
          await submitted;
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
          await tester.pump(const Duration(milliseconds: 300));
          await shoot(tester, key, 'divining-${screen.label}');
        });
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
