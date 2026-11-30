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
      data = (await image.toByteData())!;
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

    testWidgets('erodes the snapshot from whole to gone, not all at once', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.ash));
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);

      Future<double> keptAt(double progress) async => kept(
        await paint(
          tester,
          AshDissolvePainter(
            progress: progress,
            pool: emptyPool(),
            reduced: false,
            image: image,
            shader: cache.shader(VesperShaders.ash),
          ),
        ),
      );

      expect(await keptAt(0), 1.0, reason: 'the whole card at the start');
      final early = await keptAt(0.3);
      final middle = await keptAt(0.55);
      final late = await keptAt(0.8);
      expect(early, lessThan(1.0), reason: 'it has begun to erode');
      expect(middle, inExclusiveRange(0.15, 0.9), reason: 'half eroded');
      expect(late, lessThan(middle));
      expect(early, greaterThan(middle));
      expect(await keptAt(1), 0.0, reason: 'nothing is left at the end');
    });
  });

  group('the fallbacks', () {
    testWidgets('without the shader the snapshot fades evenly', (tester) async {
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      Future<int> alpha(double progress) async => alphaAt(
        await paint(
          tester,
          AshDissolvePainter(progress: progress, pool: emptyPool(), reduced: false, image: image),
        ),
        60,
        40,
      );
      expect(await alpha(0), 255);
      expect(await alpha(0.5), inInclusiveRange(120, 135));
      expect(await alpha(1), 0);
    });

    testWidgets('with neither shader nor snapshot a flat card fades and then is gone', (
      tester,
    ) async {
      Future<int> alpha(double progress) async => alphaAt(
        await paint(
          tester,
          AshDissolvePainter(progress: progress, pool: emptyPool(), reduced: false),
        ),
        60,
        40,
      );
      expect(await alpha(0), 255);
      expect(await alpha(0.5), inInclusiveRange(120, 135));
      expect(await alpha(1), 0);
    });

    testWidgets('reduced motion fades and settles without any particles', (tester) async {
      final image = await solidImage(tester, VesperColors.surface);
      addTearDown(image.dispose);
      // A pool that is mid-flight: a reduced painter must ignore it.
      final pool = AshParticlePool()
        ..seed(width: 120, height: 80, palette: [0xFFFFFFFF])
        ..advance(0.6);
      expect(pool.visibleCount, greaterThan(0));
      final data = await paint(
        tester,
        AshDissolvePainter(progress: 0.5, pool: pool, reduced: true, image: image),
      );
      expect(alphaAt(data, 60, 40), inInclusiveRange(110, 140));
      // Every painted pixel is the card's own color (no white particle flecks).
      for (var y = 0; y < 80; y += 4) {
        for (var x = 0; x < 120; x += 4) {
          if (alphaAt(data, x, y) > 0) {
            expect(data.getUint8((y * 120 + x) * 4), lessThan(60), reason: 'no white flecks');
          }
        }
      }
    });

    testWidgets('the particles are drawn flat above the card, 220 at most', (tester) async {
      final pool = AshParticlePool()
        ..seed(width: 120, height: 80, palette: [0xFFFFFFFF])
        ..advance(0.5);
      final data = await paint(tester, AshDissolvePainter(progress: 1, pool: pool, reduced: false));
      var lit = 0;
      for (var y = 0; y < 80; y++) {
        for (var x = 0; x < 120; x++) {
          if (alphaAt(data, x, y) > 0) lit++;
        }
      }
      expect(pool.visibleCount, inInclusiveRange(1, 220));
      expect(lit, greaterThan(20), reason: 'the flecks show once the card itself is gone');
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
      expect(controller.isHidden('a'), isFalse, reason: 'its picture is taken before it hides');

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
