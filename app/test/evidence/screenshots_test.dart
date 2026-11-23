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
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Renders the real app (real bundled fonts and the real mist shader) at the three
/// judged resolutions and writes PNGs. Skipped unless `VESPER_EVIDENCE_DIR` names an
/// output directory, so the normal suite stays fast and platform independent:
///
///     VESPER_EVIDENCE_DIR=build/evidence flutter test test/evidence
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

  for (final screen in TestScreen.values) {
    testWidgets('screenshot ${screen.label}', skip: out == null, (tester) async {
      debugDefaultTargetPlatformOverride = screen == TestScreen.phone
          ? TargetPlatform.android
          : TargetPlatform.windows;
      try {
        await withClock(Clock.fixed(now), () async {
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
              makeCard(
                'cup',
                createdAt: DateTime(2025, 11, 14, 9, 6),
                headline: 'The blue cup',
                text: 'Found it on the back shelf, still carrying the quiet warmth of breakfast.',
              ),
              makeCard(
                'train',
                createdAt: DateTime(2025, 11, 8, 17, 40),
                headline: 'Notes from the slow train',
                text:
                    'Counted eleven bridges before the river widened. Write down the name of '
                    'the little station with the green clock.',
              ),
              makeCard(
                'recipe',
                createdAt: DateTime(2025, 10, 22, 13, 5),
                headline: 'Grandmother\'s lentil soup',
                text:
                    'Toast the cumin first, then the onions. Lemon at the very end, never before.',
              ),
              makeCard(
                'pin',
                createdAt: DateTime(2025, 10, 1, 9, 0),
                headline: 'Keep this one close',
                text: 'A sentence worth rereading on a hard day. Pinned, so it never fades.',
                pinned: true,
              ),
              makeCard(
                'old',
                createdAt: DateTime(2025, 8, 3, 18, 30),
                headline: 'The harbor in August',
                text: 'Salt on the railings and a boy selling figs from a blue crate.',
              ),
            ]),
          );
          final cache = ShaderCache();
          addTearDown(cache.dispose);
          await tester.runAsync(() => cache.preload(VesperShaders.mist));
          final key = GlobalKey();
          await pumpVesper(
            tester,
            screen: screen,
            database: db,
            captureKey: key,
            overrides: [shaderCacheProvider.overrideWithValue(cache)],
          );
          await shoot(tester, key, 'stream-${screen.label}');

          ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
              .read(streamTabProvider.notifier)
              .select(StreamTab.all);
          await shoot(tester, key, 'stream-all-${screen.label}');
        });
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
