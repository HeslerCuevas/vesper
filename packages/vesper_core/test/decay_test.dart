import 'package:clock/clock.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 23, 12);
  DateTime daysAgo(double d) =>
      t0.subtract(Duration(microseconds: (d * Duration.microsecondsPerDay).round()));

  group('Decay.forAge knots', () {
    test('fresh window is fully crisp', () {
      expect(Decay.forAge(0), 1.0);
      expect(Decay.forAge(2.999), 1.0);
      expect(Decay.forAge(3), 1.0);
    });
    test('knot at 4 days is 0.65', () => expect(Decay.forAge(4), closeTo(0.65, 1e-12)));
    test('floor at 14 days is 0.45 and stays there', () {
      expect(Decay.forAge(14), closeTo(0.45, 1e-12));
      expect(Decay.forAge(30), 0.45);
      expect(Decay.forAge(183), 0.45);
      expect(Decay.forAge(3650), 0.45);
    });
    test('midpoint of the slow fall is linear', () {
      expect(Decay.forAge(9), closeTo(0.55, 1e-12));
    });
    test('negative ages (clock skew) count as fresh', () {
      expect(Decay.forAge(-5), 1.0);
    });
  });

  group('Decay.prominence', () {
    test('pinned cards never decay', () {
      expect(Decay.prominence(lastInteractedAt: daysAgo(400), isPinned: true, now: t0), 1.0);
    });
    test('uses the injected clock when now is omitted', () {
      final p = withClock(
        Clock.fixed(t0),
        () => Decay.prominence(lastInteractedAt: daysAgo(14), isPinned: false),
      );
      expect(p, closeTo(0.45, 1e-9));
    });
  });

  group('text floors', () {
    test('accent text never fades', () {
      expect(Decay.textAlphaFor(TextRole.accent, 0.45), 1.0);
    });
    test('primary text fades no lower than 0.55', () {
      expect(Decay.textAlphaFor(TextRole.primary, 0.45), 0.55);
      expect(Decay.textAlphaFor(TextRole.primary, 0.8), 0.8);
    });
    test('mist intensity spans 0 (fresh) to 1 (floor)', () {
      expect(Decay.mistIntensity(1.0), 0.0);
      expect(Decay.mistIntensity(0.45), closeTo(1.0, 1e-12));
    });
  });

  group('contrast math', () {
    test('matches the measured token table (SRS §5.2)', () {
      expect(contrastRatio(VesperPalette.parchment, VesperPalette.surface), closeTo(15.05, 0.01));
      expect(
        contrastRatio(VesperPalette.cursedCrimson, VesperPalette.elevated),
        closeTo(4.42, 0.01),
      );
    });
    test('white on black is 21:1', () {
      expect(contrastRatio(0xFFFFFFFF, 0xFF000000), closeTo(21, 1e-9));
    });
  });
}
