import 'dart:convert';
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
import 'package:vesper/features/capture/capture_widgets.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';

/// Spec 02 stage 3 evidence (task 10.1): a Brain Dump while recording, a Brain Dump child
/// card, a Voice-to-Table card and a crew-digested card, at 1280x720 and 390x844. The cards
/// are the real crew-digested Guest Vault entries (`app/assets/seed/guest_vault.json`).
/// Skipped unless `VESPER_EVIDENCE_DIR` names an output directory:
///
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase2-stage3 flutter test test/evidence/phase2_stage3_test.dart
void main() {
  final out = Platform.environment['VESPER_EVIDENCE_DIR'];
  final now = DateTime(2025, 11, 19, 21, 30);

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

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Map<String, dynamic> seedCard(List<dynamic> cards, String id) =>
      cards.cast<Map<String, dynamic>>().firstWhere((c) => c['id'] == id);

  String headlineOf(String id) {
    final seed =
        jsonDecode(File('assets/seed/guest_vault.json').readAsStringSync()) as Map<String, dynamic>;
    return seedCard(seed['cards'] as List<dynamic>, id)['headline'] as String;
  }

  for (final screen in [TestScreen.laptop, TestScreen.phone]) {
    testWidgets('stage 3 evidence at ${screen.label}', skip: out == null, (tester) async {
      debugDefaultTargetPlatformOverride = screen == TestScreen.phone
          ? TargetPlatform.android
          : TargetPlatform.windows;
      var current = now;
      try {
        await withClock(Clock(() => current), () async {
          final seed = jsonDecode(
            File('assets/seed/guest_vault.json').readAsStringSync(),
          ) as Map<String, dynamic>;
          final seedCards = seed['cards'] as List<dynamic>;
          final db = memoryDatabase();
          final media = MediaStore(db);
          final repo = CardRepository(db, media);

          await tester.runAsync(() async {
            final wav = await media.put(
              File('assets/seed/media/brain-dump.wav').readAsBytesSync(),
              mime: 'audio/wav',
              durationSec: 36,
            );
            final apartmentsWav = await media.put(
              File('assets/seed/media/apartments.wav').readAsBytesSync(),
              mime: 'audio/wav',
              durationSec: 12,
            );
            MemoryCard load(String id, DateTime at, {MediaRef? audio}) {
              final card = MemoryCard.fromJson(seedCard(seedCards, id));
              return card.copyWith(
                createdAt: at.toUtc(),
                lastInteractedAt: at.toUtc(),
                rawInputs: [
                  for (final r in card.rawInputs)
                    audio != null && r.kind == Modality.audio
                        ? r.copyWith(mediaId: audio.id, mime: audio.mime)
                        : r,
                ],
              );
            }

            for (final card in [
              load('card_rain', DateTime(2025, 11, 19, 20, 12)),
              load('card_begin', DateTime(2025, 11, 19, 7, 40)),
              load('card_dump', DateTime(2025, 11, 19, 21, 23), audio: wav),
              load('card_dump_gift', DateTime(2025, 11, 19, 21, 25), audio: wav),
              load('card_dump_dentist', DateTime(2025, 11, 19, 21, 24), audio: wav),
              load('card_apartments', DateTime(2025, 11, 19, 21, 10), audio: apartmentsWav),
            ]) {
              await repo.upsert(card);
            }
          });

          final cache = ShaderCache();
          addTearDown(cache.dispose);
          await tester.runAsync(() => cache.preload(VesperShaders.mist));
          final recorder = FakeRecorder();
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
              webInputBridgeProvider.overrideWithValue(FakeBridge()),
              contextStamperProvider.overrideWithValue(HangingStamper()),
            ],
          );
          final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
          final controller = container.read(captureControllerProvider.notifier);
          await settle(tester);

          Future<void> open(String headline) async {
            final card = find.widgetWithText(IndexCard, headline).first;
            await tester.ensureVisible(card);
            await tester.pump(const Duration(milliseconds: 300));
            await tester.tap(card);
            await settle(tester);
          }

          Future<void> back() async {
            if (screen != TestScreen.phone) return;
            await tester.tap(find.bySemanticsLabel('Back').first);
            await settle(tester);
            await tester.pump(const Duration(seconds: 1));
          }

          // 1. A Brain Dump while recording: timer, live waveform, the one-line hint.
          await tester.runAsync(() => controller.startRecording(toggle: true, brainDump: true));
          for (var i = 0; i < 70; i++) {
            final envelope = (i % 17) / 17;
            recorder.amps.add(
              (0.15 + 0.7 * (envelope * (1 - envelope) * 4) * ((i * 7) % 5 + 3) / 7).clamp(
                0.05,
                1.0,
              ),
            );
          }
          current = current.add(const Duration(minutes: 2, seconds: 41));
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text(brainDumpHint), findsOneWidget);
          await shoot(tester, key, 'brain-dump-recording-${screen.label}');
          await tester.runAsync(controller.cancelRecording);
          await settle(tester);

          // 2. A Brain Dump child card: names its part, plays only that part.
          await open(headlineOf('card_dump_gift'));
          expect(find.text('Play this part'), findsOneWidget);
          await shoot(tester, key, 'brain-dump-child-${screen.label}');
          await back();

          // 3. A Voice-to-Table card: the grid, the transcript and the audio alongside.
          await open(headlineOf('card_apartments'));
          expect(find.byType(Table), findsOneWidget);
          await shoot(tester, key, 'voice-to-table-${screen.label}');
          await back();

          // 4. A card digested by the crew.
          await open(headlineOf('card_rain'));
          await shoot(tester, key, 'digested-card-${screen.label}');
        });
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
