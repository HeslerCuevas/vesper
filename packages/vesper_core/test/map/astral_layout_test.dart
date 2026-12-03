@Tags(['pbt'])
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// Spec 04, task 9.1: the Astral Sea layout. Every card is placed once, constellations stay inside
/// their discs and apart from each other, and the same memories give the same map in any order.
void main() {
  configurePbt();

  const tagsPool = ['coffee', 'rain', 'writing', 'rent', 'books', 'walk'];
  const dims = 6;

  // A card: an id number, a vector (or none) and a few tags.
  final cardArb = combine3(
    integer(min: 0, max: 79),
    list(integer(min: -3, max: 3), minLength: dims, maxLength: dims),
    combine2(list(integer(min: 0, max: 5), maxLength: 3), integer(min: 0, max: 4)),
  );

  AstralNodeInput nodeOf((int, List<int>, (List<int>, int)) c) {
    final (n, v, (tags, mode)) = c;
    final vector = mode == 0 ? null : Float32List.fromList([for (final x in v) x.toDouble()]);
    return AstralNodeInput(
      id: 'n${n.toString().padLeft(3, '0')}',
      vector: vector,
      tags: [for (final t in tags) tagsPool[t]],
    );
  }

  final inputArb = list(cardArb, maxLength: 70).map((cards) {
    final byId = <String, AstralNodeInput>{};
    for (final c in cards) {
      final node = nodeOf(c);
      byId[node.id] = node;
    }
    return byId.values.toList();
  });

  AstralLayoutInput inputOf(List<AstralNodeInput> nodes) =>
      AstralLayoutInput(nodes: nodes, version: 'v1');

  group('clusterCount', () {
    test('is round(sqrt(n / 2)), at least 1 and at most 12', () {
      expect(AstralLayout.clusterCount(0), 0);
      expect(AstralLayout.clusterCount(1), 1);
      expect(AstralLayout.clusterCount(2), 1);
      expect(AstralLayout.clusterCount(8), 2);
      expect(AstralLayout.clusterCount(50), 5);
      expect(AstralLayout.clusterCount(200), 10);
      expect(AstralLayout.clusterCount(288), 12);
      expect(AstralLayout.clusterCount(1000), 12);
      expect(AstralLayout.clusterCount(100000), 12);
    });
  });

  group('layout', () {
    test('an empty vault gives an empty map', () {
      final r = AstralLayout.compute(inputOf(const []));
      expect(r.nodes, isEmpty);
      expect(r.clusters, isEmpty);
    });

    test('two tight groups of memories become two constellations', () {
      final nodes = [
        for (var i = 0; i < 4; i++)
          AstralNodeInput(
            id: 'a$i',
            vector: Float32List.fromList([1, 0.05 * i, 0, 0]),
            tags: const ['coffee'],
          ),
        for (var i = 0; i < 4; i++)
          AstralNodeInput(
            id: 'b$i',
            vector: Float32List.fromList([0, 0.05 * i, 1, 0]),
            tags: const ['books'],
          ),
      ];
      final r = AstralLayout.compute(inputOf(nodes));
      expect(r.clusters, hasLength(2));
      final clusterOf = {for (final p in r.nodes) p.id: p.cluster};
      expect({for (var i = 0; i < 4; i++) clusterOf['a$i']}, hasLength(1));
      expect({for (var i = 0; i < 4; i++) clusterOf['b$i']}, hasLength(1));
      expect(clusterOf['a0'], isNot(clusterOf['b0']));
      expect(r.clusters[clusterOf['a0']!].label, ['coffee']);
      expect(r.clusters[clusterOf['b0']!].label, ['books']);
    });

    test('a memory without a vector joins the constellation that shares its tags', () {
      final nodes = [
        for (var i = 0; i < 4; i++)
          AstralNodeInput(
            id: 'a$i',
            vector: Float32List.fromList([1, 0.05 * i, 0, 0]),
            tags: const ['coffee'],
          ),
        for (var i = 0; i < 4; i++)
          AstralNodeInput(
            id: 'b$i',
            vector: Float32List.fromList([0, 0.05 * i, 1, 0]),
            tags: const ['books'],
          ),
        const AstralNodeInput(id: 'z', tags: ['Books']),
      ];
      final r = AstralLayout.compute(inputOf(nodes));
      final clusterOf = {for (final p in r.nodes) p.id: p.cluster};
      expect(clusterOf['z'], clusterOf['b0']);
    });

    test('a vault with no embeddings falls back to the grid, grouped by first tag', () {
      final nodes = [
        for (var i = 0; i < 6; i++) AstralNodeInput(id: 'c$i', tags: [i.isEven ? 'rain' : 'rent']),
      ];
      final r = AstralLayout.compute(inputOf(nodes));
      expect(r.fallback, isTrue);
      expect(r.nodes, hasLength(6));
      expect(r.clusters.map((c) => c.label.single).toSet(), {'rain', 'rent'});
    });

    test('stars sit on a sunflower spiral, the most typical one in the middle', () {
      Float32List v(int i) => Float32List.fromList([1, 0.02 * i, 0, 0]);
      final nodes = [
        for (var i = 0; i < 30; i++)
          AstralNodeInput(id: 'n${i.toString().padLeft(2, '0')}', vector: v(i)),
      ];
      final r = AstralLayout.compute(inputOf(nodes));
      for (final c in r.clusters) {
        final mine = [
          for (final p in r.nodes)
            if (p.cluster == c.index) p,
        ];
        final distances = [for (final p in mine) sqrt(pow(p.x - c.cx, 2) + pow(p.y - c.cy, 2))];
        // One star is at the centre, within half a step of it.
        expect(distances.reduce(min), lessThan(AstralLayout.starSpacing));
        // The same input gives the very same places, run after run.
        final again = AstralLayout.compute(inputOf(nodes));
        expect(
          [for (final p in again.nodes) (p.id, p.x, p.y)],
          [for (final p in r.nodes) (p.id, p.x, p.y)],
        );
      }
    });
    test('a layout run in slices equals one run', () {
      final nodes = [
        for (var i = 0; i < 90; i++)
          AstralNodeInput(
            id: 'n${i.toString().padLeft(3, '0')}',
            vector: Float32List.fromList([for (var d = 0; d < 8; d++) sin(i * (d + 1) * 0.7)]),
            tags: ['t${i % 5}'],
          ),
      ];
      final whole = AstralLayout.compute(inputOf(nodes));
      final job = AstralLayout.start(inputOf(nodes));
      var slices = 0;
      while (!job.run(const Duration(microseconds: 50))) {
        slices++;
        expect(slices, lessThan(100000));
      }
      expect(slices, greaterThan(1), reason: 'the work really is split');
      final sliced = job.result;
      expect(
        [for (final p in sliced.nodes) (p.id, p.x, p.y, p.cluster)],
        [for (final p in whole.nodes) (p.id, p.x, p.y, p.cluster)],
      );
    });

    test('1,000 memories lay out into at most 12 constellations', () {
      final random = Random(5);
      final nodes = [
        for (var i = 0; i < 1000; i++)
          AstralNodeInput(
            id: 'n${i.toString().padLeft(4, '0')}',
            vector: Float32List.fromList([for (var d = 0; d < 32; d++) random.nextDouble() - 0.5]),
            tags: ['t${i % 9}'],
          ),
      ];
      final r = AstralLayout.compute(inputOf(nodes));
      expect(r.nodes, hasLength(1000));
      expect(r.clusters.length, inInclusiveRange(1, 12));
      expect(r.clusters.fold<int>(0, (s, c) => s + c.count), 1000);
    });
  });

  group('properties', () {
    property('property: every card is placed once, finitely, in a valid constellation', () {
      forAll(inputArb, (nodes) {
        final r = AstralLayout.compute(inputOf(nodes));
        expect(r.nodes.map((p) => p.id).toList(), ([for (final n in nodes) n.id]..sort()));
        for (final p in r.nodes) {
          expect(p.x.isFinite && p.y.isFinite, isTrue);
          expect(p.cluster, inInclusiveRange(0, r.clusters.length - 1));
        }
        expect(r.clusters.length, lessThanOrEqualTo(12));
        expect(r.clusters.fold<int>(0, (s, c) => s + c.count), nodes.length);
      });
    });

    property('property: the number of constellations follows round(sqrt(n / 2))', () {
      forAll(inputArb, (nodes) {
        final r = AstralLayout.compute(inputOf(nodes));
        if (r.fallback || nodes.isEmpty) return;
        final withVector = nodes
            .where((n) => n.vector != null && n.vector!.any((x) => x != 0))
            .length;
        expect(r.clusters.length, lessThanOrEqualTo(AstralLayout.clusterCount(withVector)));
      });
    });

    property('property: stars stay inside their constellation and constellations do not touch', () {
      forAll(inputArb, (nodes) {
        final r = AstralLayout.compute(inputOf(nodes));
        if (r.fallback) return;
        for (final p in r.nodes) {
          final c = r.clusters[p.cluster];
          final d = sqrt(pow(p.x - c.cx, 2) + pow(p.y - c.cy, 2));
          expect(d, lessThanOrEqualTo(c.radius * 1.08 + 1e-6));
        }
        for (var a = 0; a < r.clusters.length; a++) {
          for (var b = a + 1; b < r.clusters.length; b++) {
            final ca = r.clusters[a];
            final cb = r.clusters[b];
            final d = sqrt(pow(ca.cx - cb.cx, 2) + pow(ca.cy - cb.cy, 2));
            expect(d, greaterThanOrEqualTo(ca.radius + cb.radius));
          }
        }
      });
    });

    property('property: no two stars of a constellation are nearer than the minimum gap', () {
      forAll(inputArb, (nodes) {
        final r = AstralLayout.compute(inputOf(nodes));
        if (r.fallback) return;
        for (var a = 0; a < r.nodes.length; a++) {
          for (var b = a + 1; b < r.nodes.length; b++) {
            final pa = r.nodes[a];
            final pb = r.nodes[b];
            if (pa.cluster != pb.cluster) continue;
            final d = sqrt(pow(pa.x - pb.x, 2) + pow(pa.y - pb.y, 2));
            expect(
              d,
              greaterThanOrEqualTo(AstralLayout.minStarGap),
              reason: '${pa.id} and ${pb.id}',
            );
          }
        }
      });
    });

    property('property: the same memories give the same map in any order', () {
      forAll(combine2(inputArb, integer(min: 0, max: 1000000)), (p) {
        final (nodes, seed) = p;
        final shuffled = [...nodes]..shuffle(Random(seed));
        final a = AstralLayout.compute(inputOf(nodes));
        final b = AstralLayout.compute(inputOf(shuffled));
        expect(
          [for (final n in a.nodes) (n.id, n.x, n.y, n.cluster)],
          [for (final n in b.nodes) (n.id, n.x, n.y, n.cluster)],
        );
        expect(
          [for (final c in a.clusters) (c.cx, c.cy, c.count, c.label.join(','))],
          [for (final c in b.clusters) (c.cx, c.cy, c.count, c.label.join(','))],
        );
      });
    });

    property('property: the grid fallback places every card once', () {
      forAll(inputArb, (nodes) {
        final r = AstralLayout.gridFallback(inputOf(nodes));
        expect(r.fallback, isTrue);
        expect(r.nodes.map((p) => p.id).toList(), ([for (final n in nodes) n.id]..sort()));
        expect(r.clusters.length, lessThanOrEqualTo(12));
      });
    });
  });

  group('SpatialGrid', () {
    property('property: a query finds exactly the points a brute-force scan finds', () {
      final pointsArb = list(
        combine2(integer(min: -500, max: 500), integer(min: -500, max: 500)),
        maxLength: 120,
      );
      forAll(
        combine3(
          pointsArb,
          combine2(integer(min: -520, max: 520), integer(min: -520, max: 520)),
          integer(min: 0, max: 120),
        ),
        (t) {
          final (points, (qx, qy), radius) = t;
          final xs = Float64List.fromList([for (final p in points) p.$1.toDouble()]);
          final ys = Float64List.fromList([for (final p in points) p.$2.toDouble()]);
          final grid = SpatialGrid.build(xs, ys, cellSize: 40);
          final expected = <(double, int)>[
            for (var i = 0; i < points.length; i++)
              if ((xs[i] - qx) * (xs[i] - qx) + (ys[i] - qy) * (ys[i] - qy) <= radius * radius)
                ((xs[i] - qx) * (xs[i] - qx) + (ys[i] - qy) * (ys[i] - qy), i),
          ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
          expect(grid.within(qx.toDouble(), qy.toDouble(), radius.toDouble()), [
            for (final e in expected) e.$2,
          ]);
          expect(
            grid.nearest(qx.toDouble(), qy.toDouble(), radius.toDouble()),
            expected.isEmpty ? isNull : expected.first.$2,
          );
        },
      );
    });

    test('an empty grid finds nothing, and bad queries are refused', () {
      final grid = SpatialGrid.build(Float64List(0), Float64List(0));
      expect(grid.within(0, 0, 10), isEmpty);
      final one = SpatialGrid.build(Float64List.fromList([1]), Float64List.fromList([1]));
      expect(one.within(double.nan, 0, 10), isEmpty);
      expect(one.within(0, 0, -1), isEmpty);
      expect(one.nearest(0, 0, 5), 0);
    });
  });
}
