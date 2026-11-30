@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// Spec 04, task 1.2: Lab conversion, CIEDE2000, the lexicon and palette scoring.
void main() {
  configurePbt();

  group('Lab', () {
    test('sRGB reference values', () {
      expect(Lab.fromHex('#FFFFFF')!.l, closeTo(100, 0.05));
      expect(Lab.fromHex('000000')!.l, closeTo(0, 1e-9));
      final red = Lab.fromHex('#FF0000')!;
      expect(red.l, closeTo(53.24, 0.05));
      expect(red.a, closeTo(80.09, 0.1));
      expect(red.b, closeTo(67.20, 0.1));
      final gray = Lab.fromHex('#808080')!;
      expect(gray.a, closeTo(0, 0.05));
      expect(gray.b, closeTo(0, 0.05));
    });

    test('bad hex values are rejected', () {
      expect(Lab.fromHex('#12345'), isNull);
      expect(Lab.fromHex('zzzzzz'), isNull);
      expect(Lab.fromHex(''), isNull);
    });
  });

  group('CIEDE2000', () {
    // Sharma, Wu and Dalal (2005), supplementary test data.
    const data = <(Lab, Lab, double)>[
      (Lab(50, 2.6772, -79.7751), Lab(50, 0, -82.7485), 2.0425),
      (Lab(50, 3.1571, -77.2803), Lab(50, 0, -82.7485), 2.8615),
      (Lab(50, 2.8361, -74.0200), Lab(50, 0, -82.7485), 3.4412),
      (Lab(50, -1.3802, -84.2814), Lab(50, 0, -82.7485), 1.0000),
      (Lab(50, 0, 0), Lab(50, -1, 2), 2.3669),
      (Lab(50, 2.5, 0), Lab(50, 0, -2.5), 4.3065),
      (Lab(50, 2.5, 0), Lab(73, 25, -18), 27.1492),
      (Lab(50, 2.5, 0), Lab(61, -5, 29), 22.8977),
      (Lab(60.2574, -34.0099, 36.2677), Lab(60.4626, -34.1751, 39.4387), 1.2644),
      (Lab(63.0109, -31.0961, -5.8663), Lab(62.8187, -29.7946, -4.0864), 1.2630),
      (Lab(2.0776, 0.0795, -1.1350), Lab(0.9033, -0.0636, -0.5514), 0.9082),
    ];
    for (final (a, b, expected) in data) {
      test('$a vs $b = $expected', () => expect(deltaE2000(a, b), closeTo(expected, 5e-4)));
    }

    final rgb = combine3(
      integer(min: 0, max: 255),
      integer(min: 0, max: 255),
      integer(min: 0, max: 255),
    );
    Lab lab((int, int, int) c) => Lab.fromRgb(c.$1, c.$2, c.$3);

    property('property: identity is 0, and the distance is symmetric and non-negative', () {
      forAll(combine2(rgb, rgb), (p) {
        final a = lab(p.$1);
        final b = lab(p.$2);
        expect(deltaE2000(a, a), 0);
        expect(deltaE2000(a, b), closeTo(deltaE2000(b, a), 1e-9));
        expect(deltaE2000(a, b), greaterThanOrEqualTo(0));
        expect(deltaE2000(a, b).isFinite, isTrue);
      });
    });
  });

  group('lexicon', () {
    test('about 140 names or more, unique, with valid hex values', () {
      expect(colorLexicon.length, greaterThanOrEqualTo(140));
      final names = colorLexicon.map((c) => c.name).toList();
      expect(names.toSet().length, names.length);
      for (final c in colorLexicon) {
        expect(c.name, c.name.toLowerCase());
        expect(Lab.fromHex(c.hex), isNotNull, reason: c.name);
      }
    });

    test('every name maps to its own hex at distance 0', () {
      for (final c in colorLexicon) {
        final target = ColorQuery.target(c.name);
        if (target == null) {
          // Names that are usually another word are never read as colors.
          expect(['snow', 'peru', 'tan'], contains(c.name));
          continue;
        }
        expect(deltaE2000(target.lab, Lab.fromHex(c.hex)!), 0, reason: c.name);
      }
    });

    test('the first 140 entries match the backend lexicon', () {
      expect(colorLexicon.first.name, 'alice blue');
      expect(colorLexicon[139].name, 'yellow green');
      expect(colorLexicon[139].hex, '#9ACD32');
    });
  });

  group('modifiers', () {
    test('dark is darker, light is lighter, pale is lighter and less saturated', () {
      final base = ColorQuery.target('purple')!.lab;
      double chroma(Lab l) => l.a * l.a + l.b * l.b;
      expect(ColorQuery.applyModifier(base, 'dark').l, lessThan(base.l));
      expect(ColorQuery.applyModifier(base, 'deep').l, lessThan(base.l));
      expect(ColorQuery.applyModifier(base, 'light').l, greaterThan(base.l));
      final pale = ColorQuery.applyModifier(base, 'pale');
      expect(pale.l, greaterThan(base.l));
      expect(chroma(pale), lessThan(chroma(base)));
      expect(chroma(ColorQuery.applyModifier(base, 'neon')), greaterThan(chroma(base)));
    });

    test('hue is kept: dark purple stays closer to purple than to green', () {
      final dark = ColorQuery.target('purple', modifier: 'dark')!.lab;
      expect(
        deltaE2000(dark, ColorQuery.target('purple')!.lab),
        lessThan(deltaE2000(dark, ColorQuery.target('green')!.lab)),
      );
    });

    test('a gray stays gray', () {
      final lab = ColorQuery.applyModifier(ColorQuery.target('gray')!.lab, 'neon');
      expect(lab.a.abs(), lessThan(0.1));
      expect(lab.b.abs(), lessThan(0.1));
    });
  });

  group('palette scoring (Requirement 4.2)', () {
    final purple = ColorQuery.target('purple')!.lab;

    test('an exact palette color scores its share', () {
      expect(PaletteScoring.score(purple, ['#800080', '#FFFFFF'], [0.3, 0.7]), closeTo(0.3, 1e-9));
    });

    test('with no shares the palette splits evenly', () {
      expect(PaletteScoring.score(purple, ['#800080', '#FFFFFF']), closeTo(0.5, 1e-9));
    });

    test('a closer color scores higher than a farther one', () {
      final near = PaletteScoring.score(purple, ['#8A2BE2'], [1]);
      final far = PaletteScoring.score(purple, ['#FFD700'], [1]);
      expect(near, greaterThan(far));
      expect(far, 0);
    });

    test('bad hex values and missing palettes score 0', () {
      expect(PaletteScoring.score(purple, ['nope', '#12'], [1, 1]), 0);
      expect(PaletteScoring.score(purple, const []), 0);
      expect(PaletteScoring.scoreCard(ColorQuery.target('purple')!, null), 0);
    });

    final hexes = list(
      integer(min: 0, max: 0xFFFFFF).map((v) => '#${v.toRadixString(16).padLeft(6, '0')}'),
      maxLength: 8,
    );
    final shares = list(float(min: -1, max: 2, nan: false, infinity: false), maxLength: 8);

    property('property: scores stay within [0, 1] for any palette and shares', () {
      forAll(combine2(hexes, shares), (p) {
        final s = PaletteScoring.score(purple, p.$1, p.$2);
        expect(s, inInclusiveRange(0.0, 1.0));
      });
    });
  });
}
