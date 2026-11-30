import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/fx/ash_front.dart';
import 'package:vesper/fx/ash_particles.dart';

void main() {
  const palette = [0xFF6E6862, 0xFF8F877B, 0xFF3A3532];
  const ember = 0xFFC45D4D;
  const width = 372.0;
  const height = 180.0;

  AshParticlePool seeded({int seed = 7, int count = AshParticlePool.defaultCount}) =>
      AshParticlePool(count: count)
        ..seed(width: width, height: height, palette: palette, ember: ember, seed: seed);

  /// Every particle's value of [offset].
  List<double> column(AshParticlePool pool, int offset) => [
    for (var i = 0; i < pool.count; i++) pool.data[i * AshParticlePool.stride + offset],
  ];

  group('AshParticlePool', () {
    test('is a small fixed pool in preallocated typed lists', () {
      final pool = AshParticlePool();
      expect(pool.count, 132, reason: 'delicate: well under the old 220-fleck cloud');
      expect(pool.data, isA<Float32List>());
      expect(pool.data.length, pool.count * AshParticlePool.stride);
      expect(pool.colors.length, pool.count);
    });

    test('is born only on the receding front, at the moment the front passes', () {
      final pool = seeded();
      final wave = AshFront.seedValue(7);
      final born = column(pool, AshParticlePool.bornOffset);
      final xs = column(pool, AshParticlePool.xOffset);
      final ys = column(pool, AshParticlePool.yOffset);
      var onFront = 0;
      for (var i = 0; i < pool.count; i++) {
        expect(xs[i], inInclusiveRange(0, width));
        expect(ys[i], inInclusiveRange(0, height));
        expect(
          born[i],
          inInclusiveRange(AshFront.start * AshParticlePool.total, AshFront.end * 1.2 + 1e-6),
          reason: 'nothing is born before the front starts or after it has left the card',
        );
        final front =
            height - AshFront.heightAt(xs[i], born[i] / AshParticlePool.total, height, wave);
        // A draw the noise bent off the card is clamped onto its edge; every other one sits
        // exactly on the front.
        if ((front - ys[i]).abs() < 0.01) onFront++;
      }
      expect(onFront, greaterThan(pool.count * 0.9), reason: 'on the front, not scattered');
    });

    test('there is no cloud over the whole card: at any moment ash is near the front', () {
      final pool = seeded();
      final wave = AshFront.seedValue(7);
      for (final t in [0.3, 0.5, 0.7, 0.9]) {
        pool.advance(t - pool.elapsed);
        final progress = t / AshParticlePool.total;
        final fleck = AshFleck();
        var seen = 0;
        for (var i = 0; i < pool.count; i++) {
          if (!pool.sample(i, fleck)) continue;
          seen++;
          // Born where the front was, so never above where it is now (plus the waviness).
          final xBirth = pool.data[i * AshParticlePool.stride + AshParticlePool.xOffset];
          final yBirth = pool.data[i * AshParticlePool.stride + AshParticlePool.yOffset];
          final frontNow = height - AshFront.heightAt(xBirth, progress, height, wave);
          expect(yBirth, greaterThanOrEqualTo(frontNow - 2 * AshFront.amplitude));
        }
        expect(seen, inInclusiveRange(5, 110), reason: 'a light dusting at t=$t');
      }
    });

    test('about 85% are ash slivers and 15% are terracotta sparks, sized as specified', () {
      final pool = seeded(count: 4000);
      final sparks = pool.sparks.where((s) => s == 1).length / pool.count;
      expect(sparks, closeTo(0.15, 0.025));
      for (var i = 0; i < pool.count; i++) {
        final o = i * AshParticlePool.stride;
        final size = pool.data[o + AshParticlePool.sizeOffset];
        final alpha = pool.data[o + AshParticlePool.alphaOffset];
        if (pool.sparks[i] == 1) {
          expect(size, inInclusiveRange(1.0, 1.5));
        } else {
          expect(size, inInclusiveRange(1.0, 2.5));
          expect(alpha, inInclusiveRange(0.25, 0.65));
        }
      }
    });

    test('the same seed gives the same layout, another seed another one', () {
      expect(seeded().data, seeded().data);
      expect(seeded(seed: 8).data, isNot(seeded().data));
    });

    test('flecks rise on an eased curve, fade smoothly and none is left at 1.2 s', () {
      final pool = seeded();
      final fleck = AshFleck();
      final startY = column(pool, AshParticlePool.yOffset);
      final alphaSeen = <double>[];
      var peak = 0;
      for (var step = 0; step < 72; step++) {
        pool.advance(1 / 60);
        peak = peak < pool.visibleCount ? pool.visibleCount : peak;
        for (var i = 0; i < pool.count; i++) {
          if (!pool.sample(i, fleck)) continue;
          expect(fleck.y, lessThanOrEqualTo(startY[i] + 0.001), reason: 'ash only rises');
          alphaSeen.add((fleck.color >>> 24) / 255);
        }
      }
      expect(peak, inInclusiveRange(20, 120));
      expect(alphaSeen.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(0.75));
      expect(pool.isFinished, isTrue, reason: 'the 1,200 ms dissolve leaves nothing behind');
      expect(pool.visibleCount, 0);
    });

    test('a fleck leaves exactly where it was born and fades in, never pops', () {
      final pool = seeded();
      final fleck = AshFleck();
      final o = 3 * AshParticlePool.stride;
      final born = pool.data[o + AshParticlePool.bornOffset];
      pool.advance(born + 0.004);
      if (pool.sample(3, fleck)) {
        expect(fleck.x, closeTo(pool.data[o + AshParticlePool.xOffset], 0.6));
        expect(fleck.y, closeTo(pool.data[o + AshParticlePool.yOffset], 0.6));
        expect(fleck.color >>> 24, lessThan(40), reason: 'barely visible on its first frame');
      }
    });

    test('a spark is terracotta at birth and has cooled to warm stone within 250 ms', () {
      final pool = seeded(count: 400);
      final i = List.generate(pool.count, (k) => k).firstWhere((k) => pool.sparks[k] == 1);
      final o = i * AshParticlePool.stride;
      final born = pool.data[o + AshParticlePool.bornOffset];
      final fleck = AshFleck();

      int channel(int argb, int shift) => (argb >> shift) & 0xFF;

      pool.advance(born + 0.02);
      expect(pool.sample(i, fleck), isTrue);
      expect(fleck.isSpark, isTrue);
      expect(channel(fleck.color, 16), greaterThan(channel(fleck.color, 0) + 50), reason: 'warm');

      pool.advance(0.25);
      final cooled = pool.sample(i, fleck);
      if (cooled) {
        final stone = pool.colors[i];
        expect(channel(fleck.color, 16), channel(stone, 16));
        expect(channel(fleck.color, 8), channel(stone, 8));
        expect(channel(fleck.color, 0), channel(stone, 0));
      }
    });

    test('allocates nothing while it plays: the same buffers are reused', () {
      final pool = seeded();
      final data = pool.data;
      final colors = pool.colors;
      final fleck = AshFleck();
      for (var i = 0; i < 40; i++) {
        pool.advance(1 / 30);
        for (var p = 0; p < pool.count; p++) {
          pool.sample(p, fleck);
        }
      }
      expect(identical(pool.data, data), isTrue);
      expect(identical(pool.colors, colors), isTrue);
    });

    test('a zero or negative step changes nothing', () {
      final pool = seeded();
      pool
        ..advance(0)
        ..advance(-1);
      expect(pool.elapsed, 0);
    });
  });
}
