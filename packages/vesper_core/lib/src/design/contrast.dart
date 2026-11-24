import 'dart:math';

/// WCAG 2.x contrast math over opaque ARGB ints (`0xAARRGGBB`; alpha is ignored).

double _channel(int c8) {
  final c = c8 / 255.0;
  return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
}

/// Relative luminance in [0, 1].
double relativeLuminance(int argb) =>
    0.2126 * _channel((argb >> 16) & 0xFF) +
    0.7152 * _channel((argb >> 8) & 0xFF) +
    0.0722 * _channel(argb & 0xFF);

/// Contrast ratio in [1, 21] between two opaque colors, order-independent.
double contrastRatio(int a, int b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// Source-over composite of [fg] at [alpha] (clamped to [0, 1]) on opaque [bg],
/// returned as an opaque color. Channels are rounded like an 8-bit framebuffer.
int blend(int fg, int bg, double alpha) {
  final a = alpha.clamp(0.0, 1.0);
  int mix(int shift) {
    final f = (fg >> shift) & 0xFF;
    final b = (bg >> shift) & 0xFF;
    return (f * a + b * (1 - a)).round().clamp(0, 255);
  }

  return 0xFF000000 | (mix(16) << 16) | (mix(8) << 8) | mix(0);
}
