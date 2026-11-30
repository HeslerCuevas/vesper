import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/fx/ambient_clock.dart';
import 'package:vesper/fx/ember_wash.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 03 task 5.2: the restrained ember wash. It rises inside the card from the bottom
/// edge, has no border and no halo, breathes between 6 s and 2.4 s, and is static under
/// reduced motion.
void main() {
  final now = DateTime.utc(2026, 11, 29, 12);
  final calm = urgencyFor(expiresAt: now.add(const Duration(days: 3)), now: now);
  final urgent = urgencyFor(expiresAt: now.add(const Duration(minutes: 30)), now: now);

  group('EmberBreath', () {
    test('stays in [0, 1] and completes one breath per period', () {
      // phase 0 is the midpoint of the breath, rising.
      final breath = EmberBreath();
      const period = Duration(seconds: 6);
      expect(breath.advance(0, period), closeTo(0.5, 1e-9));
      expect(breath.advance(1.5, period), closeTo(1.0, 1e-9), reason: 'a quarter in: the peak');
      expect(breath.advance(3.0, period), closeTo(0.5, 1e-9));
      expect(breath.advance(4.5, period), closeTo(0.0, 1e-9), reason: 'three quarters: the dip');
      expect(breath.advance(6.0, period), closeTo(0.5, 1e-9));
      for (var t = 6.0; t < 30; t += 0.037) {
        expect(breath.advance(t, period), inInclusiveRange(0.0, 1.0));
      }
    });

    test('a shorter period speeds the breath up without jumping its phase', () {
      final breath = EmberBreath()..advance(0, const Duration(seconds: 6));
      final before = breath.advance(100, const Duration(seconds: 6));
      // Changing the period at one instant leaves the value where it was.
      expect(breath.advance(100, const Duration(milliseconds: 2400)), closeTo(before, 1e-9));
      // And from there a whole new period brings the breath back around.
      final start = breath.advance(100, const Duration(milliseconds: 2400));
      expect(breath.advance(102.4, const Duration(milliseconds: 2400)), closeTo(start, 1e-9));
    });
  });

  group('EmberWashPainter', () {
    test('is static under reduced motion: no breath means the steady alpha', () {
      expect(EmberWashPainter.alphaFor(calm, null), closeTo(0.04, 1e-9));
      expect(EmberWashPainter.alphaFor(urgent, null), closeTo(0.10, 1e-9));
    });

    test('breathing never exceeds the steady alpha', () {
      for (final b in [0.0, 0.25, 0.5, 1.0]) {
        expect(EmberWashPainter.alphaFor(urgent, b), lessThanOrEqualTo(urgent.washAlpha));
      }
    });
  });

  group('EmberWash widget', () {
    const card = Size(120, 120);

    Future<List<Color>> sample(
      WidgetTester tester,
      Urgency urgency, {
      bool reduced = false,
      List<Offset> at = const [],
    }) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialSettingsProvider.overrideWithValue(SettingsState(reducedMotion: reduced)),
          ],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AmbientClockScope(
              child: Align(
                alignment: Alignment.topLeft,
                child: RepaintBoundary(
                  key: key,
                  child: ColoredBox(
                    color: VesperColors.canvas,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: SizedBox.fromSize(
                        size: card,
                        child: ColoredBox(
                          color: VesperColors.surface,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [Positioned.fill(child: EmberWash(urgency: urgency))],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final out = <Color>[];
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = (await image.toByteData())!;
        for (final p in at) {
          final o = (p.dy.round() * image.width + p.dx.round()) * 4;
          out.add(
            Color.fromARGB(255, data.getUint8(o), data.getUint8(o + 1), data.getUint8(o + 2)),
          );
        }
      });
      return out;
    }

    int red(Color c) => (c.r * 255).round();

    // Card spans 20..140 on both axes.
    const bottom = Offset(80, 136);
    const top = Offset(80, 24);
    const outsideBelow = Offset(80, 150);
    const outsideLeft = Offset(10, 120);

    testWidgets('warms the card from its bottom edge and leaves the top alone', (tester) async {
      final px = await sample(tester, urgent, reduced: true, at: [bottom, top]);
      expect(red(px[0]), greaterThan(red(VesperColors.surface) + 3), reason: 'terracotta rises');
      expect(red(px[1]), red(VesperColors.surface), reason: 'the wash stops short of the top');
    });

    testWidgets('has no halo: nothing outside the card changes', (tester) async {
      final px = await sample(tester, urgent, reduced: true, at: [outsideBelow, outsideLeft]);
      expect(red(px[0]), red(VesperColors.canvas));
      expect(red(px[1]), red(VesperColors.canvas));
    });

    testWidgets('urgent is warmer than calm, and the hue is the same terracotta', (tester) async {
      final calmPx = (await sample(tester, calm, reduced: true, at: [bottom])).single;
      final urgentPx = (await sample(tester, urgent, reduced: true, at: [bottom])).single;
      expect(red(urgentPx), greaterThan(red(calmPx)));
      // Same hue family: red rises more than blue does, whatever the intensity.
      final surface = VesperColors.surface;
      expect(
        red(urgentPx) - red(surface),
        greaterThan((urgentPx.b * 255).round() - (surface.b * 255).round()),
      );
    });

    testWidgets('an inactive urgency paints nothing', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialSettingsProvider.overrideWithValue(const SettingsState())],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: EmberWash(urgency: Urgency.none),
          ),
        ),
      );
      expect(find.byType(CustomPaint), findsNothing);
    });

    testWidgets('reduced motion never starts the ambient clock', (tester) async {
      late BuildContext inside;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialSettingsProvider.overrideWithValue(const SettingsState(reducedMotion: true)),
          ],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AmbientClockScope(
              child: Builder(
                builder: (context) {
                  inside = context;
                  return SizedBox.fromSize(
                    size: card,
                    child: EmberWash(urgency: urgent),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(AmbientClockScope.maybeOf(inside)!.isTicking, isFalse);
    });

    testWidgets('full motion ticks the shared clock while the wash is on screen', (tester) async {
      late BuildContext inside;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialSettingsProvider.overrideWithValue(const SettingsState())],
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AmbientClockScope(
              child: Builder(
                builder: (context) {
                  inside = context;
                  return SizedBox.fromSize(
                    size: card,
                    child: EmberWash(urgency: urgent),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(AmbientClockScope.maybeOf(inside)!.isTicking, isTrue);
    });
  });
}
