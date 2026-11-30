import 'dart:math' as math;
import 'dart:typed_data';

import 'ash_front.dart';

/// One particle, as the painter draws it this frame. A single instance is reused for every
/// particle of every frame, so drawing allocates nothing.
class AshFleck {
  double x = 0;
  double y = 0;

  /// Radians. Slivers turn slowly as they rise; sparks are round and ignore it.
  double angle = 0;

  /// Longest side in dp (the diameter of a spark).
  double length = 0;

  /// Shortest side in dp.
  double thickness = 0;

  /// `0xAARRGGBB`, with the fade already in the alpha.
  int color = 0;

  bool isSpark = false;
}

/// The wave-front ash of one Ash Dissolve (spec 03 task 6.4): a fixed pool of [count]
/// particles in preallocated typed lists, so a dissolve allocates nothing while it plays.
///
/// Particles are born only on the receding front, at the moment the front passes them, and
/// not before: there is no cloud over the whole card. About 85% are ash slivers (1 to 2.5 dp
/// long, alpha 0.25 to 0.65, warm stone and charcoal) that rise a little on an eased curve
/// and fade out; the rest are terracotta micro-sparks (1 to 1.5 dp) that cool to stone in
/// 250 ms as they go up.
///
/// A particle's whole path is a function of its age, so [advance] only moves the clock.
class AshParticlePool {
  AshParticlePool({this.count = defaultCount})
    : data = Float32List(count * stride),
      colors = Uint32List(count),
      sparks = Uint8List(count);

  /// Particles per dissolve event: sparse enough to stay delicate, dense enough to read as
  /// a wave of ash.
  static const int defaultCount = 132;

  /// The length of the whole dissolve, in seconds. Every particle has faded by then.
  static const double total = 1.2;

  /// Share of the pool that are terracotta sparks, and how long they take to cool.
  static const double sparkShare = 0.15;
  static const double coolSeconds = 0.25;

  /// Floats per particle in [data].
  static const int stride = 12;

  static const int bornOffset = 0; // seconds into the dissolve
  static const int lifeOffset = 1; // seconds it lives
  static const int xOffset = 2; // where it was born (dp, card space)
  static const int yOffset = 3;
  static const int riseOffset = 4; // dp it climbs, eased out
  static const int driftOffset = 5; // dp it ends up sideways of its birth column
  static const int swayOffset = 6; // dp of sine curl
  static const int phaseOffset = 7;
  static const int angleOffset = 8;
  static const int spinOffset = 9; // radians per second
  static const int sizeOffset = 10; // length (diameter for a spark)
  static const int alphaOffset = 11; // peak alpha

  final int count;
  final Float32List data;

  /// `0xFFRRGGBB` of each particle's resting color: stone for a sliver, the spark's own
  /// cooling target for a spark.
  final Uint32List colors;

  /// 1 for a terracotta spark, 0 for an ash sliver.
  final Uint8List sparks;

  int _emberColor = 0xFFC45D4D;
  double _elapsed = 0;

  /// Seconds the pool has been advanced.
  double get elapsed => _elapsed;

  /// Lays out the particles for a card of [width] x [height] dp.
  ///
  /// [palette] are the stone and charcoal tones (`0xAARRGGBB`) a sliver may take, [ember]
  /// is the spark's color when it is born. [seed] makes the layout reproducible, and is the
  /// same value the shader gets, so the particles ride its front.
  void seed({
    required double width,
    required double height,
    required List<int> palette,
    required int ember,
    int seed = 1,
    double cornerRadius = 12,
  }) {
    assert(palette.isNotEmpty);
    final random = math.Random(seed);
    final wave = AshFront.seedValue(seed);
    _emberColor = ember | 0xFF000000;
    final inset = math.min(cornerRadius, width / 4);
    for (var i = 0; i < count; i++) {
      final spark = random.nextDouble() < sparkShare;
      // Pick a spot on the front: a height the front will pass, and a column on it.
      // Retry the odd draw where the noise has bent the front outside the card.
      var x = 0.0;
      var y = 0.0;
      var born = 0.0;
      for (var attempt = 0; attempt < 8; attempt++) {
        final reach = random.nextDouble() * height;
        final travel = (reach + AshFront.reach) / (height + 2 * AshFront.reach);
        final progress = AshFront.progressAtSweep(travel);
        x = inset + random.nextDouble() * (width - 2 * inset);
        y = height - AshFront.heightAt(x, progress, height, wave);
        born = progress * total;
        if (y >= 1 && y <= height - 1) break;
      }
      y = y.clamp(0.0, height);

      final life = math.min(
        (spark ? 0.32 : 0.42) + random.nextDouble() * 0.35,
        (total - born) * 0.98,
      );
      final o = i * stride;
      data[o + bornOffset] = born;
      data[o + lifeOffset] = life;
      data[o + xOffset] = x;
      data[o + yOffset] = y;
      data[o + riseOffset] = spark ? 8 + random.nextDouble() * 12 : 14 + random.nextDouble() * 20;
      data[o + driftOffset] = (random.nextDouble() - 0.5) * 12;
      data[o + swayOffset] = 1.5 + random.nextDouble() * 3;
      data[o + phaseOffset] = random.nextDouble() * math.pi * 2;
      data[o + angleOffset] = random.nextDouble() * math.pi;
      data[o + spinOffset] = (random.nextDouble() - 0.5) * 5;
      data[o + sizeOffset] = spark
          ? 1.0 + random.nextDouble() * 0.5
          : 1.0 + random.nextDouble() * 1.5;
      data[o + alphaOffset] = spark
          ? 0.35 + random.nextDouble() * 0.35
          : 0.25 + random.nextDouble() * 0.4;
      sparks[i] = spark ? 1 : 0;
      // A spark is born ember-colored and ends as stone, like every other particle.
      colors[i] = palette[random.nextInt(palette.length)] | 0xFF000000;
    }
    _elapsed = 0;
  }

  /// Moves the clock forward by [dt] seconds.
  void advance(double dt) {
    if (dt <= 0) return;
    _elapsed += dt;
  }

  /// Fills [out] with particle [i] as it looks now, and returns whether it is on screen.
  bool sample(int i, AshFleck out) {
    final o = i * stride;
    final age = _elapsed - data[o + bornOffset];
    final life = data[o + lifeOffset];
    if (age <= 0 || age >= life) return false;
    final u = age / life;

    // Eased rise and a sine curl that starts at zero, so a particle leaves the front from
    // exactly where it was born.
    final lift = 1 - math.pow(1 - u, 3);
    final phase = data[o + phaseOffset];
    final curl = data[o + swayOffset] * (math.sin(phase + u * math.pi * 1.1) - math.sin(phase));
    out
      ..x = data[o + xOffset] + data[o + driftOffset] * lift + curl
      ..y = data[o + yOffset] - data[o + riseOffset] * lift
      ..angle = data[o + angleOffset] + data[o + spinOffset] * age
      ..length = data[o + sizeOffset]
      ..thickness = sparks[i] == 1
          ? data[o + sizeOffset]
          : 0.55 + 0.25 * (data[o + sizeOffset] - 1) / 1.5
      ..isSpark = sparks[i] == 1;

    final fadeIn = _smoothstep(0, 0.10, u);
    final fadeOut = 1 - _smoothstep(0.25, 1, u);
    final alpha = (data[o + alphaOffset] * fadeIn * fadeOut).clamp(0.0, 1.0);

    var rgb = colors[i];
    if (sparks[i] == 1) rgb = _mix(_emberColor, rgb, _smoothstep(0, coolSeconds, age));
    out.color = (((alpha * 255).round()) << 24) | (rgb & 0x00FFFFFF);
    return alpha > 0.004;
  }

  /// Whether particle [i] is on screen right now.
  bool isVisible(int i) {
    final o = i * stride;
    final age = _elapsed - data[o + bornOffset];
    return age > 0 && age < data[o + lifeOffset];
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
      final o = i * stride;
      if (_elapsed < data[o + bornOffset] + data[o + lifeOffset]) return false;
    }
    return true;
  }

  static double _smoothstep(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// Linear mix of two opaque `0xFFRRGGBB` colors.
  static int _mix(int a, int b, double t) {
    int channel(int shift) {
      final from = (a >> shift) & 0xFF;
      final to = (b >> shift) & 0xFF;
      return (from + (to - from) * t).round().clamp(0, 255);
    }

    return 0xFF000000 | (channel(16) << 16) | (channel(8) << 8) | channel(0);
  }
}
