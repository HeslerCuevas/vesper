import 'dart:math' as math;
import 'dart:typed_data';

/// The particles of one Ash Dissolve: a fixed pool of [count] flecks in preallocated typed
/// lists, so a dissolve allocates nothing while it plays (spec 03 task 6.4).
///
/// Each particle is six floats in [data]: `x, y, vx, vy, life, size`. `life` runs from 1
/// (alive) to 0 (gone); a particle with a delay stays put, invisible, until its turn. Flecks
/// start on a jittered grid over the card, rise against a gentle negative gravity, drift
/// sideways on a slow curl and fade. Their colors come from the card snapshot when it could
/// be read, and from the ash palette otherwise.
class AshParticlePool {
  AshParticlePool({this.count = defaultCount})
    : data = Float32List(count * stride),
      delays = Float32List(count),
      phases = Float32List(count),
      colors = Uint32List(count);

  /// Particles per dissolve event.
  static const int defaultCount = 220;

  /// Floats per particle in [data].
  static const int stride = 6;

  static const int xOffset = 0;
  static const int yOffset = 1;
  static const int vxOffset = 2;
  static const int vyOffset = 3;
  static const int lifeOffset = 4;
  static const int sizeOffset = 5;

  /// Seconds a fleck lives once it starts, and the spread of start times.
  static const double lifetime = 0.7;
  static const double maxDelay = 0.45;

  /// Negative gravity, dp per second squared (up is negative y).
  static const double lift = 46;

  final int count;

  /// `x, y, vx, vy, life, size` per particle.
  final Float32List data;

  /// Seconds before each particle starts to move.
  final Float32List delays;

  /// A per-particle phase for the sideways drift.
  final Float32List phases;

  /// `0xAARRGGBB` per particle (the alpha is applied while drawing).
  final Uint32List colors;

  double _elapsed = 0;

  /// Seconds the pool has been advanced.
  double get elapsed => _elapsed;

  /// Scatters the pool over a card of [width] x [height] dp.
  ///
  /// [pixels] is the snapshot as straight RGBA (`pixelWidth` x `pixelHeight`), used to color
  /// each fleck like the card under it; null (or a transparent pixel) falls back to
  /// [palette]. [seed] makes the layout reproducible.
  void seed({
    required double width,
    required double height,
    required List<int> palette,
    Uint8List? pixels,
    int pixelWidth = 0,
    int pixelHeight = 0,
    int seed = 1,
  }) {
    assert(palette.isNotEmpty);
    final random = math.Random(seed);
    // A jittered grid: columns x rows >= count, aspect following the card.
    final cols = math.max(1, math.sqrt(count * width / math.max(1, height)).ceil());
    final rows = math.max(1, (count / cols).ceil());
    for (var i = 0; i < count; i++) {
      final cell = i % (cols * rows);
      final cx = (cell % cols + random.nextDouble()) / cols;
      final cy = (cell ~/ cols + random.nextDouble()) / rows;
      final o = i * stride;
      data[o + xOffset] = (cx * width).clamp(0.0, width);
      data[o + yOffset] = (cy * height).clamp(0.0, height);
      data[o + vxOffset] = (random.nextDouble() - 0.5) * 26;
      data[o + vyOffset] = -(12 + random.nextDouble() * 34);
      data[o + lifeOffset] = 1;
      data[o + sizeOffset] = 1.6 + random.nextDouble() * 2.6;
      // Fleck near the top of the card go last: the card burns from the bottom up.
      delays[i] = ((1 - cy) * 0.55 + random.nextDouble() * 0.45) * maxDelay;
      phases[i] = random.nextDouble() * math.pi * 2;
      colors[i] = _colorAt(
        cx,
        cy,
        palette: palette,
        pixels: pixels,
        pixelWidth: pixelWidth,
        pixelHeight: pixelHeight,
        pick: random.nextInt(palette.length),
      );
    }
    _elapsed = 0;
  }

  static int _colorAt(
    double u,
    double v, {
    required List<int> palette,
    required Uint8List? pixels,
    required int pixelWidth,
    required int pixelHeight,
    required int pick,
  }) {
    if (pixels != null && pixelWidth > 0 && pixelHeight > 0) {
      final px = (u * (pixelWidth - 1)).round();
      final py = (v * (pixelHeight - 1)).round();
      final at = (py * pixelWidth + px) * 4;
      if (at + 3 < pixels.length && pixels[at + 3] > 40) {
        return (0xFF << 24) | (pixels[at] << 16) | (pixels[at + 1] << 8) | pixels[at + 2];
      }
    }
    return palette[pick];
  }

  /// Moves every particle forward by [dt] seconds.
  void advance(double dt) {
    if (dt <= 0) return;
    _elapsed += dt;
    for (var i = 0; i < count; i++) {
      final o = i * stride;
      final started = _elapsed - delays[i];
      if (started <= 0) continue;
      // Only the time since this particle started counts, never the whole step.
      final step = math.min(dt, started);
      final life = data[o + lifeOffset];
      if (life <= 0) continue;
      final drift = math.sin(_elapsed * 2.1 + phases[i]) * 9;
      data[o + xOffset] += (data[o + vxOffset] + drift) * step;
      data[o + vyOffset] -= lift * step;
      data[o + yOffset] += data[o + vyOffset] * step;
      data[o + lifeOffset] = math.max(0, life - step / lifetime);
    }
  }

  /// Whether particle [i] has started and is still alive.
  bool isVisible(int i) => _elapsed > delays[i] && data[i * stride + lifeOffset] > 0;

  /// The opacity of particle [i]: it fades in quickly and out slowly.
  double alphaOf(int i) {
    if (!isVisible(i)) return 0;
    final life = data[i * stride + lifeOffset];
    final fadeIn = math.min(1.0, (_elapsed - delays[i]) / 0.08);
    return (life * life * fadeIn).clamp(0.0, 1.0);
  }

  /// How many particles are on screen right now.
  int get visibleCount {
    var n = 0;
    for (var i = 0; i < count; i++) {
      if (isVisible(i)) n++;
    }
    return n;
  }

  /// True once every particle has finished.
  bool get isFinished {
    for (var i = 0; i < count; i++) {
      if (data[i * stride + lifeOffset] > 0) return false;
    }
    return true;
  }
}
