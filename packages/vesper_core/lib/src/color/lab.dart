import 'dart:math' as math;

/// A color in CIE L*a*b* (D65 white point).
class Lab {
  const Lab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;

  /// Converts an sRGB color given as `#RRGGBB` or `RRGGBB`. Returns null for anything else.
  static Lab? fromHex(String hex) {
    final h = hex.startsWith('#') ? hex.substring(1) : hex;
    if (h.length != 6) return null;
    final value = int.tryParse(h, radix: 16);
    if (value == null) return null;
    return fromRgb((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF);
  }

  /// Converts 8-bit sRGB channels.
  static Lab fromRgb(int r, int g, int b) {
    double lin(int c) {
      final v = c / 255.0;
      return v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    }

    final rl = lin(r);
    final gl = lin(g);
    final bl = lin(b);
    final x = (rl * 0.4124564 + gl * 0.3575761 + bl * 0.1804375) / 0.95047;
    final y = rl * 0.2126729 + gl * 0.7151522 + bl * 0.0721750;
    final z = (rl * 0.0193339 + gl * 0.1191920 + bl * 0.9503041) / 1.08883;

    double f(double t) {
      const delta = 6.0 / 29.0;
      return t > delta * delta * delta
          ? math.pow(t, 1.0 / 3.0).toDouble()
          : t / (3 * delta * delta) + 4.0 / 29.0;
    }

    final fx = f(x);
    final fy = f(y);
    final fz = f(z);
    return Lab(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
  }

  @override
  bool operator ==(Object other) => other is Lab && other.l == l && other.a == a && other.b == b;

  @override
  int get hashCode => Object.hash(l, a, b);

  @override
  String toString() => 'Lab($l, $a, $b)';
}

/// CIEDE2000 color difference (Sharma, Wu and Dalal 2005), with kL = kC = kH = 1.
///
/// Symmetric, zero for equal colors, and about 1 for a just-noticeable difference.
double deltaE2000(Lab c1, Lab c2) {
  double rad(double deg) => deg * math.pi / 180.0;
  double deg(double r) => r * 180.0 / math.pi;

  final cBar = (math.sqrt(c1.a * c1.a + c1.b * c1.b) + math.sqrt(c2.a * c2.a + c2.b * c2.b)) / 2;
  final cBar7 = math.pow(cBar, 7).toDouble();
  final g = 0.5 * (1 - math.sqrt(cBar7 / (cBar7 + 6103515625.0))); // 25^7
  final a1 = (1 + g) * c1.a;
  final a2 = (1 + g) * c2.a;
  final cp1 = math.sqrt(a1 * a1 + c1.b * c1.b);
  final cp2 = math.sqrt(a2 * a2 + c2.b * c2.b);

  double hue(double b, double a) {
    if (b == 0 && a == 0) return 0;
    final h = deg(math.atan2(b, a));
    return h < 0 ? h + 360 : h;
  }

  final hp1 = hue(c1.b, a1);
  final hp2 = hue(c2.b, a2);

  final dLp = c2.l - c1.l;
  final dCp = cp2 - cp1;
  double dhp;
  if (cp1 * cp2 == 0) {
    dhp = 0;
  } else if ((hp2 - hp1).abs() <= 180) {
    dhp = hp2 - hp1;
  } else if (hp2 - hp1 > 180) {
    dhp = hp2 - hp1 - 360;
  } else {
    dhp = hp2 - hp1 + 360;
  }
  final dHp = 2 * math.sqrt(cp1 * cp2) * math.sin(rad(dhp) / 2);

  final lBarP = (c1.l + c2.l) / 2;
  final cBarP = (cp1 + cp2) / 2;
  double hBarP;
  if (cp1 * cp2 == 0) {
    hBarP = hp1 + hp2;
  } else if ((hp1 - hp2).abs() <= 180) {
    hBarP = (hp1 + hp2) / 2;
  } else if (hp1 + hp2 < 360) {
    hBarP = (hp1 + hp2 + 360) / 2;
  } else {
    hBarP = (hp1 + hp2 - 360) / 2;
  }

  final t =
      1 -
      0.17 * math.cos(rad(hBarP - 30)) +
      0.24 * math.cos(rad(2 * hBarP)) +
      0.32 * math.cos(rad(3 * hBarP + 6)) -
      0.20 * math.cos(rad(4 * hBarP - 63));
  final dTheta = 30 * math.exp(-math.pow((hBarP - 275) / 25, 2).toDouble());
  final cBarP7 = math.pow(cBarP, 7).toDouble();
  final rC = 2 * math.sqrt(cBarP7 / (cBarP7 + 6103515625.0));
  final lm50 = (lBarP - 50) * (lBarP - 50);
  final sL = 1 + (0.015 * lm50) / math.sqrt(20 + lm50);
  final sC = 1 + 0.045 * cBarP;
  final sH = 1 + 0.015 * cBarP * t;
  final rT = -math.sin(rad(2 * dTheta)) * rC;

  final termL = dLp / sL;
  final termC = dCp / sC;
  final termH = dHp / sH;
  return math.sqrt(termL * termL + termC * termC + termH * termH + rT * termC * termH);
}
