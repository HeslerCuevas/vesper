import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/fx/ash_particles.dart';

void main() {
  const palette = [0xFF8F8A80, 0xFFC96442];

  AshParticlePool seeded({int seed = 7, Uint8List? pixels, int pw = 0, int ph = 0}) =>
      AshParticlePool()..seed(
        width: 372,
        height: 180,
        palette: palette,
        pixels: pixels,
        pixelWidth: pw,
        pixelHeight: ph,
        seed: seed,
      );

  group('AshParticlePool', () {
    test('is 220 particles in preallocated typed lists', () {
      final pool = AshParticlePool();
      expect(pool.count, 220);
      expect(pool.data, isA<Float32List>());
      expect(pool.data.length, 220 * AshParticlePool.stride);
      expect(pool.colors.length, 220);
    });

    test('scatters every particle inside the card, alive and not yet moving', () {
      final pool = seeded();
      for (var i = 0; i < pool.count; i++) {
        final o = i * AshParticlePool.stride;
        expect(pool.data[o + AshParticlePool.xOffset], inInclusiveRange(0, 372));
        expect(pool.data[o + AshParticlePool.yOffset], inInclusiveRange(0, 180));
        expect(pool.data[o + AshParticlePool.lifeOffset], 1);
        expect(pool.data[o + AshParticlePool.sizeOffset], inInclusiveRange(1.5, 4.5));
      }
      expect(pool.visibleCount, 0, reason: 'nothing shows before the first step');
    });

    test('the same seed gives the same layout, another seed another one', () {
      expect(seeded().data, seeded().data);
      expect(seeded(seed: 8).data, isNot(seeded().data));
    });

    test('flecks rise and fade, and none is left after 1.2 s', () {
      final pool = seeded();
      final startY = Float32List.fromList([
        for (var i = 0; i < pool.count; i++)
          pool.data[i * AshParticlePool.stride + AshParticlePool.yOffset],
      ]);
      var t = 0.0;
      var peak = 0;
      while (t < 1.2 - 1e-9) {
        pool.advance(1 / 60);
        t += 1 / 60;
        peak = peak < pool.visibleCount ? pool.visibleCount : peak;
        for (var i = 0; i < pool.count; i++) {
          expect(pool.alphaOf(i), inInclusiveRange(0.0, 1.0));
        }
      }
      expect(peak, greaterThan(60), reason: 'a real cloud, not a handful');
      expect(pool.isFinished, isTrue, reason: 'the 1,200 ms dissolve leaves nothing behind');
      var rose = 0;
      for (var i = 0; i < pool.count; i++) {
        if (pool.data[i * AshParticlePool.stride + AshParticlePool.yOffset] < startY[i]) rose++;
      }
      expect(rose, pool.count, reason: 'ash rises (negative gravity)');
    });

    test('allocates nothing while it plays: the same buffers are reused', () {
      final pool = seeded();
      final data = pool.data;
      final colors = pool.colors;
      for (var i = 0; i < 40; i++) {
        pool.advance(1 / 30);
      }
      expect(identical(pool.data, data), isTrue);
      expect(identical(pool.colors, colors), isTrue);
    });

    test('colors come from the snapshot where it is opaque, the palette elsewhere', () {
      // A 2x1 snapshot: left pixel opaque red, right pixel transparent.
      final pixels = Uint8List.fromList([200, 10, 20, 255, 0, 0, 0, 0]);
      final pool = seeded(pixels: pixels, pw: 2, ph: 1);
      final reds = pool.colors.where((c) => c == 0xFFC80A14).length;
      final fromPalette = pool.colors.where(palette.contains).length;
      expect(reds, greaterThan(0));
      expect(fromPalette, greaterThan(0));
      expect(reds + fromPalette, pool.count);
    });

    test('a zero or negative step changes nothing', () {
      final pool = seeded();
      final before = Float32List.fromList(pool.data);
      pool
        ..advance(0)
        ..advance(-1);
      expect(pool.data, before);
      expect(pool.elapsed, 0);
    });
  });
}
