import 'dart:io';
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:clock/clock.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/expiry/expiry_providers.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/features/triage/card_menu.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 03 stage 2 evidence (task 6.6): the ember breathing and the ash dissolve at
/// 1280x720, as numbered PNG frames that `docs/evidence/phase3/make_gifs.py` turns into GIFs.
/// Skipped unless `VESPER_EVIDENCE_DIR` names an output directory:
///
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase3 flutter test test/evidence/phase3_test.dart
///     python ../docs/evidence/phase3/make_gifs.py
void main() {
  final out = Platform.environment['VESPER_EVIDENCE_DIR'];
  final now = DateTime(2025, 11, 19, 21, 30);

  Future<void> save(WidgetTester tester, GlobalKey key, String path) async {
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$path')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  MemoryCard card(
    String id,
    String headline,
    String text, {
    Duration? expiresIn,
    DateTime? at,
    bool pinned = false,
  }) => makeCard(
    id,
    createdAt: at ?? DateTime(2025, 11, 19, 20, 12),
    headline: headline,
    text: text,
    pinned: pinned,
    expiresAt: expiresIn == null ? null : now.add(expiresIn),
  );

  final cards = [
    card(
      'parking',
      'Parked on level 3, by the lift',
      'Level 3, row F, right by the lift. The ticket is in the glove box.',
      expiresIn: const Duration(minutes: 8),
      at: DateTime(2025, 11, 19, 21, 24),
    ),
    card(
      'library',
      'Return the library book',
      'The tide book is due back at the library on Saturday morning.',
      expiresIn: const Duration(days: 3),
      at: DateTime(2025, 11, 19, 19, 40),
    ),
    card(
      'rain',
      'The room after rain',
      'The whole apartment felt rinsed clean. I opened the window and listened to the gutters.',
    ),
    card(
      'begin',
      'A softer way to begin',
      'Start with one page before opening the day. Keep the first thought unedited.',
      at: DateTime(2025, 11, 19, 7, 40),
    ),
  ];

  Future<(GlobalKey, CardRepository)> pumpScene(
    WidgetTester tester,
    DateTime Function() current, {
    bool reduced = false,
    TestScreen screen = TestScreen.laptop,
    List<MemoryCard>? scene,
  }) async {
    final db = memoryDatabase();
    final repo = CardRepository(db, MediaStore(db));
    await tester.runAsync(() => storeAll(repo, scene ?? cards));
    final shaders = ShaderCache();
    await tester.runAsync(() => shaders.preload(VesperShaders.ash));
    final key = GlobalKey();
    await pumpVesper(
      tester,
      screen: screen,
      database: db,
      settings: SettingsState(reducedMotion: reduced),
      overrides: [shaderCacheProvider.overrideWithValue(shaders)],
      captureKey: key,
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    return (key, repo);
  }

  testWidgets('ember breathing, calm and urgent', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await withClock(Clock(() => now), () async {
        final (key, _) = await pumpScene(tester, () => now);
        // 24 frames, 250 ms apart: six seconds, one calm breath and two and a half urgent ones.
        for (var i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 250));
          await save(tester, key, 'frames/ember/${i.toString().padLeft(2, '0')}.png');
        }
        await save(tester, key, 'ember-breathing-1280x720.png');
      });
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('ember under reduced motion is a still wash', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await withClock(Clock(() => now), () async {
        final (key, _) = await pumpScene(tester, () => now, reduced: true);
        await tester.pump(const Duration(milliseconds: 600));
        await save(tester, key, 'ember-reduced-motion-1280x720.png');
        await tester.pump(const Duration(seconds: 3));
        await save(tester, key, 'ember-reduced-motion-later-1280x720.png');
      });
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  for (final reduced in [false, true]) {
    final tag = reduced ? 'reduced' : 'full';
    testWidgets('ash dissolve, $tag motion', skip: out == null, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      var current = now;
      try {
        await withClock(Clock(() => current), () async {
          final (key, repo) = await pumpScene(tester, () => current, reduced: reduced);
          final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
          final sweeper = container.read(expirySweeperProvider);

          // Three frames of the card before the end of its 8 minutes.
          var n = 0;
          Future<void> frame() async {
            await save(tester, key, 'frames/ash-$tag/${(n++).toString().padLeft(2, '0')}.png');
          }

          // Every frame is 40 ms apart (25 fps) so the GIF plays at the pace it was rendered.
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 40));
            await frame();
          }
          current = now.add(const Duration(minutes: 8, seconds: 1));
          var done = false;
          sweeper.sweep().whenComplete(() => done = true).ignore();
          var ms = 0;
          while (!done && ms < 3000) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
            await tester.pump(const Duration(milliseconds: 40));
            ms += 40;
            await frame();
            if (!reduced && ms == 600) await save(tester, key, 'ash-dissolve-mid-1280x720.png');
          }
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 40));
            await frame();
          }
          expect(await tester.runAsync(() => repo.get('parking')), isNull);
          await save(tester, key, 'ash-dissolve-after-$tag-1280x720.png');
        });
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  // Stills for the design critique: the lanes, the card menu and the touch triage.
  final lanesScene = [
    ...cards,
    card(
      'cup',
      'The blue cup',
      'Found it on the back shelf, still carrying the quiet warmth of breakfast.',
      at: DateTime(2025, 11, 17, 9, 6),
      pinned: true,
    ),
  ];

  testWidgets('lanes and the card menu', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await withClock(Clock(() => now), () async {
        final (key, _) = await pumpScene(tester, () => now, scene: lanesScene);
        final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
        container.read(streamTabProvider.notifier).select(StreamTab.all);
        await tester.pump(const Duration(milliseconds: 600));
        await save(tester, key, 'lanes-1280x720.png');

        // Hover the second expiring card and open its menu.
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: const Offset(1, 1));
        addTearDown(mouse.removePointer);
        await mouse.moveTo(
          tester.getCenter(find.widgetWithText(IndexCard, 'Return the library book')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await save(tester, key, 'card-hover-1280x720.png');
        await tester.tap(find.byType(CardMenuButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await save(tester, key, 'card-menu-1280x720.png');
      });
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('swipe tray and pin on a phone', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await withClock(Clock(() => now), () async {
        final (key, _) = await pumpScene(
          tester,
          () => now,
          screen: TestScreen.phone,
          scene: lanesScene,
        );
        final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
        container.read(streamTabProvider.notifier).select(StreamTab.all);
        await tester.pump(const Duration(milliseconds: 600));
        await save(tester, key, 'phone-stream-390x844.png');

        final target = find.widgetWithText(IndexCard, 'Return the library book');
        // A thumb moves in small steps. Pulled right past the threshold, held: the pin shows
        // behind the card, lit.
        Future<void> pull(TestGesture touch, double step, int steps) async {
          for (var i = 0; i < steps; i++) {
            await touch.moveBy(Offset(step, 0));
            await tester.pump(const Duration(milliseconds: 16));
          }
        }

        var touch = await tester.startGesture(tester.getCenter(target));
        await pull(touch, 18, 7);
        await tester.pump(const Duration(milliseconds: 100));
        await save(tester, key, 'phone-swipe-pin-390x844.png');
        await touch.up();
        // The first frame starts the slide back; the next ones play it.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        // Swiped left: the tray.
        touch = await tester.startGesture(tester.getCenter(target));
        await pull(touch, -18, 8);
        await touch.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await save(tester, key, 'phone-swipe-tray-390x844.png');
      });
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
