@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/arbitraries.dart';
import 'support/pbt.dart';

/// PBT P1 (decay monotonicity, bounds, pin immunity) and P2 (contrast floor).
void main() {
  configurePbt();

  // Ages from 10 days in the future (clock skew) to 3 years, with the knots and
  // values just around them as edge cases.
  final knots = <double>[-10, 0, 3, 3 + 1e-9, 4, 4 - 1e-9, 14, 14 + 1e-9, 1095];
  final ageArb = combine2(
    integer(min: 0, max: 7),
    float(min: -10, max: 1095, nan: false, infinity: false),
  ).map((p) => p.$1 == 0 ? knots[p.$2.abs().round() % knots.length] : p.$2);

  property('property: prominence is non-increasing in age', () {
    forAll(combine2(ageArb, ageArb), (p) {
      final (a, b) = p.$1 <= p.$2 ? p : (p.$2, p.$1);
      expect(Decay.forAge(b), lessThanOrEqualTo(Decay.forAge(a)));
    });
  });

  property('property: prominence stays within [0.45, 1.0]', () {
    forAll(ageArb, (age) {
      final p = Decay.forAge(age);
      expect(p, inInclusiveRange(Decay.floorProminence, 1.0));
    });
  });

  property('property: cards touched within 3 days are fully crisp', () {
    forAll(float(min: -10, max: 3, nan: false, infinity: false), (age) {
      expect(Decay.forAge(age), 1.0);
    });
  });

  property('property: prominence is continuous (no jumps at the knots)', () {
    forAll(ageArb, (age) {
      const h = 1e-6;
      expect((Decay.forAge(age + h) - Decay.forAge(age)).abs(), lessThan(1e-4));
    });
  });

  property('property: pinned cards never decay, under any clock', () {
    forAll(combine2(instantArb(), instantArb()), (p) {
      expect(Decay.prominence(lastInteractedAt: p.$1, isPinned: true, now: p.$2), 1.0);
    });
  });

  property('property: card prominence equals the age curve of its last interaction', () {
    forAll(combine3(instantArb(), instantArb(), boolean()), (p) {
      final (touched, now, pinned) = p;
      final expected = pinned ? 1.0 : Decay.forAge(Decay.daysBetween(touched, now));
      expect(Decay.prominence(lastInteractedAt: touched, isPinned: pinned, now: now), expected);
    });
  });

  // Decayed cards only ever render on Decay.decaySurface: lifting a card to
  // `elevated` (hover, focus, drawer) also restores full prominence. The first run
  // of this suite found why that rule matters: silverAsh on `elevated` at
  // prominence 0.356 is only 4.39:1 (seed 1064251673). Hence two properties.
  property('property: decayed text stays >= 4.5:1 on the decay surface at every level', () {
    final pairs = textPairings.where((p) => p.surfaces.contains(Decay.decaySurface)).toList();
    forAll(
      combine2(
        integer(min: 0, max: pairs.length - 1),
        float(min: 0, max: 1, nan: false, infinity: false),
      ),
      (p) {
        final pairing = pairs[p.$1];
        final contrast = Decay.renderedContrast(
          textColor: pairing.color,
          role: pairing.role,
          surface: Decay.decaySurface,
          prominence: p.$2,
        );
        expect(
          contrast,
          greaterThanOrEqualTo(4.5),
          reason: '${pairing.name} on the decay surface at prominence ${p.$2}',
        );
      },
    );
  });

  test('every allowed text/surface pairing is >= 4.5:1 at full prominence', () {
    for (final pairing in textPairings) {
      for (final surface in pairing.surfaces) {
        final contrast = Decay.renderedContrast(
          textColor: pairing.color,
          role: pairing.role,
          surface: surface,
          prominence: 1.0,
        );
        expect(
          contrast,
          greaterThanOrEqualTo(4.5),
          reason: '${pairing.name} on 0x${surface.toRadixString(16)}',
        );
      }
    }
  });

  test('filled controls: every label on its fill is >= 4.5:1', () {
    for (final pairing in filledPairings) {
      expect(
        contrastRatio(pairing.label, pairing.fill),
        greaterThanOrEqualTo(4.5),
        reason: pairing.name,
      );
    }
  });

  test('regression: secondary text may not decay on elevated', () {
    // Found by P2 in the first palette (4.39:1 at prominence 0.356). Decay only ever
    // happens on `surface`; hovering lifts a card to `elevated` AND restores full
    // prominence. This pins the reason: on `elevated` the faded text really is < 4.5:1.
    expect(Decay.decaySurface, VesperPalette.surface);
    var worst = double.infinity;
    for (var i = 0; i <= 1000; i++) {
      worst = [
        worst,
        Decay.renderedContrast(
          textColor: VesperPalette.textSecondary,
          role: TextRole.secondary,
          surface: VesperPalette.elevated,
          prominence: i / 1000,
        ),
      ].reduce((a, b) => a < b ? a : b);
    }
    expect(worst, lessThan(4.5));
  });
}
