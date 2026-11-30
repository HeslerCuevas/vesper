import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/fx/ambient_clock.dart';
import 'package:vesper/fx/ash_dissolve.dart';
import 'package:vesper/fx/ash_front.dart';
import 'package:vesper/fx/ash_particles.dart';
import 'package:vesper/fx/ash_stage.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';
import 'package:vesper/theme/vesper_colors.dart';

/// Spec 03 task 6.4 and 6.5: the Ash Dissolve, its shader and its fallbacks, its timing,
/// and the sound and haptic hooks.
void main() {
  const size = Size(120, 80);

  Future<ui.Image> solidImage(WidgetTester tester, Color color) async {
    late ui.Image image;
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(Offset.zero & size, Paint()..color = color);
      image = await recorder.endRecording().toImage(size.width.toInt(), size.height.toInt());
    });
    return image;
  }

  /// Paints [painter] on a transparent background and returns the image's RGBA bytes.
  Future<ByteData> paint(WidgetTester tester, CustomPainter painter) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: CustomPaint(size: size, painter: painter),
          ),
        ),
      ),
    );
    late ByteData data;
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      data = (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
    });
    return data;
  }

  int alphaAt(ByteData data, int x, int y) => data.getUint8((y * size.width.toInt() + x) * 4 + 3);

  /// Fraction of a coarse grid of pixels that is still painted (alpha above half).
  double kept(ByteData data) {
    var on = 0;
    var total = 0;
    for (var y = 3; y < size.height; y += 6) {
      for (var x = 3; x < size.width; x += 6) {
        total++;
        if (alphaAt(data, x, y) > 127) on++;
      }
    }
    return on / total;
  }

  AshParticlePool emptyPool() => AshParticlePool();

  group('ash.frag', () {
    testWidgets('compiles, and ONE instance is shared like the mist shader', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.ash));
      expect(cache.hasFailed(VesperShaders.ash), isFalse, reason: 'ash.frag must compile');
      expect(identical(cache.shader(VesperShaders.ash), cache.shader(VesperShaders.ash)), isTrue);
    });

    /// A card-sized snapshot, the shader and a painter at [progress] on [seed].
    Future<ByteData> erode(
      WidgetTester tester,
      ShaderCache cache,
      ui.Image image,
      double progress, {
      int seed = 5,
    }) => paint(
      tester,
      AshDissolvePainter(
        progress: progress,
        pool: emptyPool(),
        reduced: false,
        seed: seed,
        image: image,
        shader: cache.shader(VesperShaders.ash),
      ),
    );

    testWidgets('erodes the snapshot from the bottom edge up, not all at once', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.ash));
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);

      Future<double> keptAt(double progress) async =>
          kept(await erode(tester, cache, image, progress));

      expect(await keptAt(0), 1.0, reason: 'the whole card at the start');
      final early = await keptAt(0.3);
      final middle = await keptAt(0.5);
      final late = await keptAt(0.7);
      expect(early, lessThan(1.0), reason: 'it has begun to erode');
      expect(middle, inExclusiveRange(0.15, 0.9), reason: 'about half eroded');
      expect(late, lessThan(middle));
      expect(early, greaterThan(middle));
      expect(await keptAt(1), 0.0, reason: 'nothing is left at the end');

      // Bottom-up, continuing the ember wash: at the half-way mark the bottom rows are gone
      // and the top rows are still paper, in every column.
      final data = await erode(tester, cache, image, 0.5);
      for (var x = 6; x < size.width; x += 12) {
        expect(alphaAt(data, x, 2), 255, reason: 'top of column $x is paper');
        expect(alphaAt(data, x, 77), lessThan(40), reason: 'bottom of column $x is gone');
      }
    });

    testWidgets('the front is the line AshFront describes, so the ash can ride it', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.ash));
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      final wave = AshFront.seedValue(5);

      for (final progress in [0.25, 0.4, 0.55, 0.7]) {
        final data = await erode(tester, cache, image, progress);
        for (var x = 5; x < size.width; x += 10) {
          // The first row from the top that is no longer (nearly) opaque is the front.
          var row = 0;
          while (row < size.height && alphaAt(data, x, row) > 200) {
            row++;
          }
          final expected = (size.height - AshFront.heightAt(x + 0.5, progress, size.height, wave))
              .clamp(0.0, size.height);
          expect(
            row.toDouble(),
            closeTo(expected, 3.0),
            reason: 'column $x at progress $progress: shader and AshFront agree',
          );
        }
      }
    });

    testWidgets('the edge is a soft, restrained hairline: no binary holes, no fire, no glow', (
      tester,
    ) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.ash));
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      final accent = VesperColors.accent;
      final accentSaturation = ((accent.r - accent.b) * 255).round();

      final wave = AshFront.seedValue(5);
      for (final progress in [0.2, 0.3, 0.4, 0.5]) {
        final data = await erode(tester, cache, image, progress);
        for (var x = 5; x < size.width; x += 10) {
          final front = size.height - AshFront.heightAt(x + 0.5, progress, size.height, wave);
          if (front < 6 || front > size.height - 12) continue; // the front is off the card here
          var soft = 0; // partly transparent: the feathered edge and the ash behind it
          var warm = 0; // visibly terracotta: the hairline
          for (var y = 0; y < size.height; y++) {
            final a = alphaAt(data, x, y);
            if (a > 20 && a < 235) soft++;
            final o = (y * size.width.toInt() + x) * 4;
            final r = data.getUint8(o);
            final b = data.getUint8(o + 2);
            // Below alpha 20 a straight color is mostly rounding noise.
            if (a > 20) {
              expect(
                r - b,
                lessThanOrEqualTo(accentSaturation),
                reason: 'never hotter than the accent',
              );
              expect(r, lessThanOrEqualTo((accent.r * 255).round()), reason: 'no bright orange');
            }
            if (a > 100 && r - b > 30) warm++;
          }
          expect(soft, greaterThanOrEqualTo(3), reason: 'a soft edge at column $x, not a cut-out');
          expect(warm, lessThanOrEqualTo(3), reason: 'the hairline is 1 to 2 dp, column $x');
        }
      }
    });

    testWidgets('behind the front is a fringe of charred warm stone', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.ash));
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      final data = await erode(tester, cache, image, 0.5);
      final ash = VesperColors.ash;
      var stone = 0;
      var red = 0;
      for (var y = 0; y < size.height; y++) {
        for (var x = 0; x < size.width; x++) {
          final o = (y * size.width.toInt() + x) * 4;
          final a = data.getUint8(o + 3);
          if (a < 40 || a > 110) continue;
          // A translucent pixel behind the front is warm stone, not blue and not hot.
          expect(data.getUint8(o + 2), lessThanOrEqualTo(data.getUint8(o)), reason: 'warm');
          red += data.getUint8(o);
          stone++;
        }
      }
      expect(stone, greaterThan(40), reason: 'there is a fringe of ash behind the front');
      // On average the fringe is the ash color, give or take the edge blending into paper.
      final ashRed = (ash.r * 255).round();
      expect(red / stone, inInclusiveRange(ashRed - 40, ashRed + 30));
    });
  });

  group('the fallbacks', () {
    testWidgets('without the shader the snapshot is wiped from the bottom up, softly', (
      tester,
    ) async {
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      Future<ByteData> wipe(double progress) => paint(
        tester,
        AshDissolvePainter(
          progress: progress,
          pool: emptyPool(),
          reduced: false,
          seed: 5,
          image: image,
        ),
      );

      final start = await wipe(0);
      expect(alphaAt(start, 60, 4), 255);
      expect(alphaAt(start, 60, 76), 255);
      final middle = await wipe(0.5);
      expect(alphaAt(middle, 60, 3), 255, reason: 'the top is still paper');
      expect(alphaAt(middle, 60, 77), lessThan(40), reason: 'the bottom is gone');
      var soft = 0;
      for (var y = 0; y < size.height; y++) {
        final a = alphaAt(middle, 60, y);
        if (a > 20 && a < 235) soft++;
      }
      expect(soft, greaterThanOrEqualTo(3), reason: 'a gradient wipe, not a hard cut');
      expect(kept(await wipe(0.3)), greaterThan(kept(middle)));
      expect(kept(await wipe(0.7)), lessThan(kept(middle)));
      expect(alphaAt(await wipe(1), 60, 40), 0);
    });

    testWidgets('with neither shader nor snapshot a flat card is wiped the same way', (
      tester,
    ) async {
      Future<ByteData> wipe(double progress) => paint(
        tester,
        AshDissolvePainter(progress: progress, pool: emptyPool(), reduced: false, seed: 5),
      );
      expect(alphaAt(await wipe(0), 60, 40), 255);
      final middle = await wipe(0.5);
      expect(alphaAt(middle, 60, 3), 255);
      expect(alphaAt(middle, 60, 77), lessThan(40));
      expect(alphaAt(await wipe(1), 60, 40), 0);
    });

    testWidgets('the wipe follows the same wavy front as the shader', (tester) async {
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      final wave = AshFront.seedValue(5);
      final data = await paint(
        tester,
        AshDissolvePainter(progress: 0.5, pool: emptyPool(), reduced: false, seed: 5, image: image),
      );
      for (var x = 5; x < size.width; x += 10) {
        var row = 0;
        while (row < size.height && alphaAt(data, x, row) > 200) {
          row++;
        }
        final expected = (size.height - AshFront.heightAt(x.toDouble(), 0.5, size.height, wave))
            .clamp(0.0, size.height);
        // The mask turns clear a few dp below the front, so the opaque part ends a little
        // above or on it.
        expect(row.toDouble(), closeTo(expected, 8.0), reason: 'column $x');
      }
    });

    testWidgets('reduced motion fades and settles without any ash', (tester) async {
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      // A pool that is mid-flight: a reduced painter must ignore it.
      final pool = AshParticlePool()
        ..seed(width: 120, height: 80, palette: [0xFFFFFFFF], ember: 0xFFFFFFFF)
        ..advance(0.6);
      expect(pool.visibleCount, greaterThan(0));
      final data = await paint(
        tester,
        AshDissolvePainter(progress: 0.5, pool: pool, reduced: true, image: image),
      );
      expect(alphaAt(data, 60, 40), inInclusiveRange(110, 140));
      // Every painted pixel is the card's own color (no white flecks).
      for (var y = 0; y < 80; y += 4) {
        for (var x = 0; x < 120; x += 4) {
          if (alphaAt(data, x, y) > 0) {
            expect(data.getUint8((y * 120 + x) * 4), lessThan(60), reason: 'no white flecks');
          }
        }
      }
    });

    testWidgets('the ash is drawn flat above the card: slivers and sparks, no more than 132', (
      tester,
    ) async {
      final pool = AshParticlePool()
        ..seed(width: 120, height: 80, palette: [0xFFFFFFFF], ember: 0xFFFFFFFF, cornerRadius: 4)
        ..advance(0.5);
      final data = await paint(tester, AshDissolvePainter(progress: 1, pool: pool, reduced: false));
      var lit = 0;
      for (var y = 0; y < 80; y++) {
        for (var x = 0; x < 120; x++) {
          if (alphaAt(data, x, y) > 0) lit++;
        }
      }
      expect(pool.visibleCount, inInclusiveRange(1, 132));
      expect(lit, greaterThan(8), reason: 'the ash shows once the card itself is gone');
      expect(lit, lessThan(400), reason: 'a dusting, not a cloud');
    });
  });

  group('the stage', () {
    late AshStageController controller;
    late List<String> started;

    /// Pumps a stage with one card ("a") in it. [reduced] switches the setting on.
    Future<void> pumpStage(
      WidgetTester tester, {
      bool reduced = false,
      Future<ui.Image?> Function(RenderBox box)? snapshot,
    }) async {
      started = [];
      tester.view
        ..physicalSize = const Size(400, 300)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final shaders = ShaderCache();
      final container = ProviderContainer(
        overrides: [
          initialSettingsProvider.overrideWithValue(SettingsState(reducedMotion: reduced)),
          shaderCacheProvider.overrideWithValue(shaders),
          dissolveStartHookProvider.overrideWithValue(() => started.add('start')),
          if (snapshot != null)
            ashStageProvider.overrideWith((ref) {
              final c = AshStageController(
                shaders: shaders,
                isReduced: () => reduced,
                onDissolveStart: (_) => started.add('start'),
                snapshotOverride: snapshot,
              );
              ref.onDispose(c.dispose);
              return c;
            }),
        ],
      );
      addTearDown(container.dispose);
      controller = container.read(ashStageProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AmbientClockScope(
              child: Stack(
                children: [
                  const Positioned(
                    left: 40,
                    top: 50,
                    width: 200,
                    height: 90,
                    child: DissolveTarget(
                      cardId: 'a',
                      child: ColoredBox(color: VesperColors.surface, child: SizedBox.expand()),
                    ),
                  ),
                  const Positioned.fill(child: AshStage()),
                ],
              ),
            ),
          ),
        ),
      );
    }

    /// Advances virtual time in 16 ms frames until [future] completes; returns the elapsed ms.
    Future<int> elapsedUntilDone(WidgetTester tester, Future<void> future) async {
      var done = false;
      unawaited(future.whenComplete(() => done = true));
      var ms = 0;
      while (!done && ms < 4000) {
        await tester.pump(const Duration(milliseconds: 16));
        ms += 16;
      }
      return ms;
    }

    testWidgets('finds a visible card, and an unknown or off-screen one is not on screen', (
      tester,
    ) async {
      await pumpStage(tester);
      expect(controller.isOnScreen('a'), isTrue);
      expect(controller.isOnScreen('missing'), isFalse);
    });

    testWidgets('a dissolve hides the card, plays 1,200 ms and finishes within 1.5 s', (
      tester,
    ) async {
      await pumpStage(tester);
      final done = controller.dissolve('a');
      await tester.pump();

      final ms = await elapsedUntilDone(tester, done);
      expect(ms, lessThanOrEqualTo(1500), reason: 'the sweeper never waits longer than 1.5 s');
      expect(ms, greaterThanOrEqualTo(1200), reason: 'a full 1,200 ms of ash');
      expect(controller.isHidden('a'), isTrue, reason: 'hidden until the card is deleted');
      expect(controller.events, isEmpty, reason: 'the overlay is gone');
      expect(started, ['start'], reason: 'the crackle and haptic hook fire once');

      controller.release('a');
      await tester.pump();
      expect(controller.isHidden('a'), isFalse);
    });

    testWidgets('the card hides only once its picture has been taken', (tester) async {
      final gate = Completer<ui.Image?>();
      await pumpStage(tester, snapshot: (_) => gate.future);
      final done = controller.dissolve('a');
      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.isHidden('a'), isFalse, reason: 'still waiting for the picture');
      gate.complete(null);
      await tester.pump(const Duration(milliseconds: 20));
      expect(controller.isHidden('a'), isTrue);
      await elapsedUntilDone(tester, done);
    });

    testWidgets('reduced motion is a 200 ms fade', (tester) async {
      await pumpStage(tester, reduced: true);
      final ms = await elapsedUntilDone(tester, controller.dissolve('a'));
      expect(ms, lessThanOrEqualTo(150 + 200 + 48));
      expect(started, ['start']);
    });

    testWidgets('a snapshot that never arrives still dissolves, as a flat fading card', (
      tester,
    ) async {
      await pumpStage(tester, snapshot: (_) => Completer<ui.Image?>().future);
      final done = controller.dissolve('a');
      await tester.pump(const Duration(milliseconds: 200));
      expect(controller.events, hasLength(1));
      expect(controller.events.single.image, isNull);
      final ms = await elapsedUntilDone(tester, done);
      expect(ms + 200, lessThanOrEqualTo(1500), reason: 'still inside the sweeper limit');
      expect(controller.events, isEmpty);
    });

    testWidgets('a snapshot that throws is the same: nothing is lost', (tester) async {
      await pumpStage(tester, snapshot: (_) async => throw StateError('texture lost'));
      final ms = await elapsedUntilDone(tester, controller.dissolve('a'));
      expect(ms, lessThanOrEqualTo(1500));
      expect(controller.isHidden('a'), isTrue);
      expect(started, ['start']);
    });

    testWidgets('the real snapshot is taken from the card before it hides', (tester) async {
      await pumpStage(tester);
      final done = controller.dissolve('a');
      // The engine answers 	oImage on its own thread, in real time.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 20));
      expect(controller.events.single.image, isNotNull);
      expect(controller.events.single.rect.size, const Size(200, 90));
      await elapsedUntilDone(tester, done);
    });

    testWidgets('the overlay draws over the card and takes no taps', (tester) async {
      await pumpStage(tester);
      unawaited(controller.dissolve('a'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(AshDissolveOverlay), findsOneWidget);
      final rect = tester.getRect(find.byType(AshDissolveOverlay));
      expect(rect, const Rect.fromLTWH(40, 50, 200, 90));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('a second request while one is playing joins it', (tester) async {
      await pumpStage(tester);
      final first = controller.dissolve('a');
      final second = controller.dissolve('a');
      expect(identical(first, second), isTrue);
      await elapsedUntilDone(tester, first);
      expect(started, ['start']);
    });

    testWidgets('a card that is not registered completes at once without hiding anything', (
      tester,
    ) async {
      await pumpStage(tester);
      await controller.dissolve('ghost');
      expect(controller.events, isEmpty);
      expect(controller.isHidden('ghost'), isFalse);
    });
  });

  group('slot collapse: the stream settles as the ash clears', () {
    late AshStageController controller;
    final below = GlobalKey();

    /// A 90 dp card at y=40 with a 30 dp neighbor under it. The test window is 400 x 300.
    Future<void> pumpColumn(WidgetTester tester, {bool reduced = false}) async {
      tester.view
        ..physicalSize = const Size(400, 300)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final shaders = ShaderCache();
      final container = ProviderContainer(
        overrides: [
          initialSettingsProvider.overrideWithValue(SettingsState(reducedMotion: reduced)),
          shaderCacheProvider.overrideWithValue(shaders),
          dissolveStartHookProvider.overrideWithValue(() {}),
        ],
      );
      addTearDown(container.dispose);
      controller = container.read(ashStageProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AmbientClockScope(
              child: Stack(
                children: [
                  Column(
                    children: [
                      const SizedBox(height: 40),
                      const DissolveTarget(
                        cardId: 'a',
                        child: SizedBox(
                          width: 200,
                          height: 90,
                          child: ColoredBox(color: VesperColors.surface),
                        ),
                      ),
                      SizedBox(key: below, width: 200, height: 30),
                    ],
                  ),
                  const Positioned.fill(child: AshStage()),
                ],
              ),
            ),
          ),
        ),
      );
    }

    double belowTop(WidgetTester tester) => tester.getTopLeft(find.byKey(below)).dy;

    /// Plays the dissolve of 'a' and records where the neighbor sits on every frame.
    Future<List<double>> play(WidgetTester tester) async {
      final tops = <double>[];
      var done = false;
      unawaited(controller.dissolve('a').whenComplete(() => done = true));
      var ms = 0;
      while (!done && ms < 3000) {
        await tester.pump(const Duration(milliseconds: 16));
        ms += 16;
        tops.add(belowTop(tester));
      }
      return tops;
    }

    testWidgets('the neighbor rises smoothly during the front and stays up until deletion', (
      tester,
    ) async {
      await pumpColumn(tester);
      expect(belowTop(tester), 130);
      final tops = await play(tester);

      expect(tops.first, 130, reason: 'nothing moves until the front is well up the card');
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], lessThanOrEqualTo(tops[i - 1] + 0.001), reason: 'it only rises');
        expect(tops[i - 1] - tops[i], lessThan(14), reason: 'eased: no frame jumps');
      }
      expect(tops.last, 40, reason: 'the 90 dp slot has closed completely');
      expect(controller.isHidden('a'), isTrue);

      // The sweeper deletes the card now: nothing is left to snap.
      controller.release('a');
      await tester.pump();
      expect(controller.isHidden('a'), isFalse, reason: 'a card that was kept comes back');
      expect(belowTop(tester), 130, reason: 'and takes its slot back');
    });

    testWidgets('it never closes faster than the front has cleared the card', (tester) async {
      await pumpColumn(tester);
      var done = false;
      unawaited(controller.dissolve('a').whenComplete(() => done = true));
      var ms = 0;
      while (!done && ms < 3000) {
        await tester.pump(const Duration(milliseconds: 16));
        ms += 16;
        final progress = (ms / 1200).clamp(0.0, 1.0);
        final closed = 130 - belowTop(tester);
        // The slot closes by at most what the front has already eaten from the bottom
        // (the 16 dp gap and the wave are slack), so the next card never rises under ash.
        final eaten = (AshFront.sweep(progress) * (90 + 2 * AshFront.reach) - AshFront.reach).clamp(
          0.0,
          90.0,
        );
        expect(closed, lessThanOrEqualTo(eaten + 16 + 1), reason: 'at ms');
      }
    });

    testWidgets('under reduced motion nothing moves until the card is deleted', (tester) async {
      await pumpColumn(tester, reduced: true);
      final tops = await play(tester);
      expect(tops.toSet(), {130.0}, reason: 'a 200 ms fade, no collapse, no movement');
    });
  });

  group('crackle and haptic hooks (task 6.5)', () {
    testWidgets('audio on plays the crackle; audio off stays silent; the haptic always taps', (
      tester,
    ) async {
      for (final audioOn in [true, false]) {
        var crackles = 0;
        var taps = 0;
        final container = ProviderContainer(
          overrides: [
            initialSettingsProvider.overrideWithValue(SettingsState(audioOn: audioOn)),
            crackleSoundProvider.overrideWithValue(() => crackles++),
            dissolveHapticProvider.overrideWithValue(() async => taps++),
          ],
        );
        addTearDown(container.dispose);
        container.read(dissolveStartHookProvider)();
        expect(crackles, audioOn ? 1 : 0, reason: 'audio on: $audioOn');
        expect(taps, 1);
      }
    });

    testWidgets('the default haptic is a heavy impact on phones and nothing elsewhere', (
      tester,
    ) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments as String);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final container = ProviderContainer();
      addTearDown(container.dispose);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await container.read(dissolveHapticProvider)();
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await container.read(dissolveHapticProvider)();
      debugDefaultTargetPlatformOverride = null;

      expect(calls, ['HapticFeedbackType.heavyImpact']);
    });
  });
}
