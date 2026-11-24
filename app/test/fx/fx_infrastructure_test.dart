import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/motion.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/fx/ambient_clock.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';
import 'package:vesper/theme/vesper_colors.dart';

void main() {
  group('AmbientClock', () {
    testWidgets('runs only while somebody listens and it is active', (tester) async {
      final clock = AmbientClock(vsync: const TestVSync());
      addTearDown(clock.dispose);
      expect(clock.isTicking, isFalse);

      void listener() {}
      clock.addListener(listener);
      expect(clock.isTicking, isTrue);

      clock.active = false;
      expect(clock.isTicking, isFalse, reason: 'paused while hidden');
      clock.active = true;
      expect(clock.isTicking, isTrue);

      clock.removeListener(listener);
      expect(clock.isTicking, isFalse, reason: 'nobody is listening');
    });

    testWidgets('is limited to its frame rate', (tester) async {
      final clock = AmbientClock(vsync: tester, maxFps: 30);
      var ticks = 0;
      clock.addListener(() => ticks++);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      // 60 frames at ~62 fps is about one second; a 30 fps cap allows about 30 updates.
      expect(ticks, inInclusiveRange(25, 33));
      clock.dispose();
    });

    testWidgets('time never runs backwards across a pause', (tester) async {
      final clock = AmbientClock(vsync: tester);
      clock.addListener(() {});
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final before = clock.seconds;
      expect(before, greaterThan(0.3));
      clock.active = false;
      clock.active = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(clock.seconds, greaterThanOrEqualTo(before));
      clock.dispose();
    });

    testWidgets('the scope pauses when the app is hidden and when motion is reduced', (
      tester,
    ) async {
      late BuildContext inside;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialSettingsProvider.overrideWithValue(const SettingsState())],
          child: AmbientClockScope(
            child: Builder(
              builder: (context) {
                inside = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      final clock = AmbientClockScope.maybeOf(inside)!;
      expect(clock.active, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(clock.active, isFalse, reason: 'browser tab hidden');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(clock.active, isTrue);

      final container = ProviderScope.containerOf(inside);
      container.read(platformReducedMotionProvider.notifier).set(value: true);
      await tester.pump();
      expect(clock.active, isFalse, reason: 'reduced motion');
    });
  });

  group('ShaderCache', () {
    test('a failing load falls back and is logged exactly once', () async {
      final logs = <String>[];
      final cache = ShaderCache(
        loader: (asset) => Future<ui.FragmentProgram>.error(StateError('no gpu')),
        log: logs.add,
      );
      await cache.preload(VesperShaders.mist);
      await cache.preload(VesperShaders.mist);
      expect(cache.shader(VesperShaders.mist), isNull);
      expect(cache.hasFailed(VesperShaders.mist), isTrue);
      expect(cache.isReady(VesperShaders.mist), isFalse);
      expect(logs, hasLength(1));
      expect(logs.single, contains('fallback'));
    });

    test('an unknown asset falls back instead of throwing', () async {
      final logs = <String>[];
      final cache = ShaderCache(log: logs.add);
      await cache.preload('shaders/does_not_exist.frag');
      expect(cache.shader('shaders/does_not_exist.frag'), isNull);
      expect(logs, hasLength(1));
    });

    testWidgets('the mist shader compiles and ONE instance is shared', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.mist));
      expect(cache.hasFailed(VesperShaders.mist), isFalse, reason: 'mist.frag must compile');
      final a = cache.shader(VesperShaders.mist);
      final b = cache.shader(VesperShaders.mist);
      expect(a, isNotNull);
      expect(identical(a, b), isTrue);
    });
  });

  group('MistVeil', () {
    Future<List<Color>> render(
      WidgetTester tester,
      List<double> prominences, {
      ShaderCache? cache,
    }) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            if (cache != null) shaderCacheProvider.overrideWithValue(cache),
            initialSettingsProvider.overrideWithValue(const SettingsState(reducedMotion: true)),
          ],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
                key: key,
                child: ColoredBox(
                  color: VesperColors.surface,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final p in prominences)
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: MistVeil(prominence: p, child: const SizedBox.expand()),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final samples = <Color>[];
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = (await image.toByteData())!;
        for (var i = 0; i < prominences.length; i++) {
          // A pixel in the left margin of each card, and one in its center.
          for (final x in [i * 120 + 8, i * 120 + 60]) {
            final offset = (60 * image.width + x) * 4;
            samples.add(
              Color.fromARGB(
                255,
                data.getUint8(offset),
                data.getUint8(offset + 1),
                data.getUint8(offset + 2),
              ),
            );
          }
        }
      });
      return samples;
    }

    final surface = VesperColors.surface;
    int red(Color c) => (c.r * 255).round();

    testWidgets('a crisp card paints nothing', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.mist));
      final samples = await render(tester, [1.0], cache: cache);
      expect(red(samples[0]), red(surface));
      expect(red(samples[1]), red(surface));
    });

    testWidgets('the shader haze lives in the margins and stays faint under the text', (
      tester,
    ) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.mist));
      final samples = await render(tester, [0.45], cache: cache);
      final margin = red(samples[0]);
      final center = red(samples[1]);
      expect(margin, greaterThan(red(surface) + 6), reason: 'visible haze in the margin');
      // Under the text the veil is at most 4%: mist (143) over surface (20) is +5.
      expect(center - red(surface), lessThanOrEqualTo(6), reason: 'GR-05: veil under text <= 4%');
    });

    testWidgets('ONE shared shader renders each card at its own intensity', (tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.mist));
      // Three cards, three intensities, drawn in one frame with the same shader.
      final samples = await render(tester, [0.45, 0.7, 1.0], cache: cache);
      final heavy = red(samples[0]);
      final light = red(samples[2]);
      final none = red(samples[4]);
      expect(heavy, greaterThan(light), reason: 'uniforms are set per card, per draw');
      expect(light, greaterThan(none));
      expect(none, red(surface));
    });

    testWidgets('without a shader the fallback painter still draws the veil', (tester) async {
      final samples = await render(tester, [0.45]);
      expect(red(samples[0]), greaterThan(red(surface) + 6));
    });
  });
}
