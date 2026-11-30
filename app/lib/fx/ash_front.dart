import 'dart:math' as math;

/// The geometry of one Ash Dissolve: a wavy front that rises from the card's bottom edge to
/// its top edge, and the slot collapse that follows it.
///
/// `shaders/ash.frag` computes the same front on the GPU (the constants and the noise below
/// are mirrored there line for line), so the painter can put the wave-front ash exactly on
/// the edge the shader draws. `ash_dissolve_test.dart` renders the shader and checks the two
/// agree.
///
/// Everything here is a pure function of time, so a frame never depends on the one before.
abstract final class AshFront {
  /// Progress (0 to 1 of the 1,200 ms) at which the front starts to rise, and at which it
  /// has passed the top edge. After [end] only the last slivers are still fading.
  static const double start = 0.0;
  static const double end = 0.80;

  /// How far, in dp, noise bends the front up or down from a straight line.
  static const double amplitude = 16;

  /// Width of one noise cell across the card, in dp.
  static const double cell = 52;

  /// How far past the card's edges the front starts and ends, so the whole card is intact
  /// at progress 0 and nothing (not even the 8 dp ash fringe) is left at [end]. The wave
  /// ramps in and out (see [displacement]), so this can stay small and no time is spent on
  /// empty space.
  static const double reach = 12;

  /// The noise offset (0 to 100) that gives each card its own wave, from the event's seed.
  static double seedValue(int seed) => (seed.abs() % 1000) / 10.0;

  /// The front's travel, 0 to 1: half a steady climb and half an ease-in-out sine, so it
  /// leaves the bottom edge gently, keeps moving, and settles as it reaches the top.
  static double sweep(double progress) {
    final t = ((progress - start) / (end - start)).clamp(0.0, 1.0);
    return 0.5 * t + 0.25 * (1 - math.cos(math.pi * t));
  }

  /// The inverse of [sweep]: the progress at which the front has travelled [travel].
  static double progressAtSweep(double travel) {
    final target = travel.clamp(0.0, 1.0);
    var lo = 0.0;
    var hi = 1.0;
    for (var i = 0; i < 30; i++) {
      final mid = (lo + hi) / 2;
      final value = 0.5 * mid + 0.25 * (1 - math.cos(math.pi * mid));
      if (value < target) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return start + (lo + hi) / 2 * (end - start);
  }

  /// How much of the card's slot has collapsed, 0 (full height) to 1 (none).
  ///
  /// The slot starts to close once the front is well up the card and finishes with it, on
  /// an ease-in-out curve. It never runs ahead of [sweep]: the card below only rises into
  /// space the front has already cleared, so it never slides under falling ash.
  static double collapse(double progress) {
    final t = ((progress - 0.30) / (end - 0.30)).clamp(0.0, 1.0);
    return t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;
  }

  /// Displacement of the front, in dp, at column [x]. [travel] is [sweep], and [seed] varies
  /// the shape from card to card (0 to 100). The wave is flat where the front enters and
  /// leaves the card and fully formed through the middle.
  static double displacement(double x, double travel, double seed) {
    final ramp = _smoothstep(0, 0.2, travel) * (1 - _smoothstep(0.8, 1, travel));
    return amplitude * (fbm(x / cell, travel * 1.4 + seed) - 0.5) * 2.2 * ramp;
  }

  static double _smoothstep(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// The front's height above the card's bottom edge at column [x]: below [cardHeight]
  /// is gone, above is still paper.
  static double heightAt(double x, double progress, double cardHeight, double seed) {
    final travel = sweep(progress);
    final line = -reach + travel * (cardHeight + 2 * reach);
    return line + displacement(x, travel, seed);
  }

  // Value noise, the same hash and the same octaves as ash.frag.

  static double _fract(double v) => v - v.floorToDouble();

  /// Dave Hoskins' hash without sine, 2 in and 1 out, in [0, 1).
  static double hash(double x, double y) {
    var a = _fract(x * 0.1031);
    var b = _fract(y * 0.1031);
    var c = _fract(x * 0.1031);
    final d = a * (b + 33.33) + b * (c + 33.33) + c * (a + 33.33);
    a += d;
    b += d;
    c += d;
    return _fract((a + b) * c);
  }

  static double _quintic(double t) => t * t * t * (t * (t * 6 - 15) + 10);

  static double valueNoise(double x, double y) {
    final ix = x.floorToDouble();
    final iy = y.floorToDouble();
    final u = _quintic(x - ix);
    final v = _quintic(y - iy);
    final a = hash(ix, iy);
    final b = hash(ix + 1, iy);
    final c = hash(ix, iy + 1);
    final d = hash(ix + 1, iy + 1);
    final bottom = a + (b - a) * u;
    final top = c + (d - c) * u;
    return bottom + (top - bottom) * v;
  }

  /// Four octaves of [valueNoise], normalised to [0, 1].
  static double fbm(double x, double y) {
    var sum = 0.0;
    var amp = 0.5;
    var norm = 0.0;
    var px = x;
    var py = y;
    for (var i = 0; i < 4; i++) {
      sum += amp * valueNoise(px, py);
      norm += amp;
      px = px * 2.03 + 17.1;
      py = py * 2.03 + 9.2;
      amp *= 0.42;
    }
    return sum / norm;
  }
}
