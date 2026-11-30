import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;
import 'package:vesper_core/vesper_core.dart';

import '../stream/card_text.dart';

/// A thread between two memories, as the map needs it.
@immutable
class AstralEdge {
  const AstralEdge(this.a, this.b, {this.contradiction = false});

  final String a;
  final String b;
  final bool contradiction;
}

/// A person who has a dossier, with the memories that mention them.
@immutable
class AstralPerson {
  const AstralPerson({required this.id, required this.name, required this.cardIds});

  final String id;
  final String name;
  final List<String> cardIds;
}

/// A wax-seal node: a dossier placed among the memories that mention the person.
class AstralSeal {
  const AstralSeal({
    required this.id,
    required this.name,
    required this.initial,
    required this.x,
    required this.y,
    required this.stars,
  });

  final String id;
  final String name;
  final String initial;
  final double x;
  final double y;

  /// Indexes of the stars it is linked to.
  final List<int> stars;
}

/// Everything the Astral Sea draws and hit-tests, in map units (spec 04, task 9.2).
///
/// Built once per layout and card change, as flat arrays: the painter walks 1,000 stars
/// without allocating anything, and [grid] answers "which star is under this point" in a few cell
/// lookups. Star size follows recency and brightness follows prominence (design, "Astral Sea").
class AstralScene {
  AstralScene._({
    required this.version,
    required this.ids,
    required this.titles,
    required this.xs,
    required this.ys,
    required this.radii,
    required this.brightness,
    required this.clusterOf,
    required this.threadA,
    required this.threadB,
    required this.threadContradiction,
    required this.skeletonA,
    required this.skeletonB,
    required this.seals,
    required this.clusters,
    required this.bounds,
    required this.grid,
    required this.fallback,
  }) : indexOf = {for (var i = 0; i < ids.length; i++) ids[i]: i};

  final String version;
  final List<String> ids;
  final List<String> titles;
  final Float64List xs;
  final Float64List ys;

  /// Star radius in map units.
  final Float64List radii;

  /// 0 to 1: how bright the star shines.
  final Float64List brightness;
  final List<int> clusterOf;

  /// Memory Threads as pairs of star indexes.
  final Int32List threadA;
  final Int32List threadB;
  final List<bool> threadContradiction;

  /// The faint hairlines that join each star to its nearest neighbor in its constellation.
  final Int32List skeletonA;
  final Int32List skeletonB;
  final List<AstralSeal> seals;
  final List<AstralCluster> clusters;

  /// (minX, minY, maxX, maxY) of everything drawn.
  final (double, double, double, double) bounds;
  final SpatialGrid grid;
  final bool fallback;
  final Map<String, int> indexOf;

  int get length => ids.length;
  bool get isEmpty => ids.isEmpty;

  static const minStarRadius = 2.2;
  static const maxStarRadius = 5.4;

  /// How a memory looks on the map: new memories are bigger, rested ones are brighter.
  static double radiusFor(DateTime createdAt, DateTime now) {
    final days = math.max(0, now.difference(createdAt).inMinutes) / 1440;
    final recency = math.exp(-days / 90);
    return minStarRadius + (maxStarRadius - minStarRadius) * recency;
  }

  /// Builds the scene of [layout] for [cards]. Cards the layout does not know yet are left out;
  /// threads and dossier links to missing cards are skipped.
  factory AstralScene.build({
    required AstralLayoutResult layout,
    required Map<String, MemoryCard> cards,
    required List<AstralEdge> threads,
    required List<AstralPerson> people,
    required DateTime now,
  }) {
    final placed = [
      for (final p in layout.nodes)
        if (cards.containsKey(p.id)) p,
    ];
    final n = placed.length;
    final ids = [for (final p in placed) p.id];
    final xs = Float64List(n);
    final ys = Float64List(n);
    final radii = Float64List(n);
    final brightness = Float64List(n);
    final titles = <String>[];
    final clusterOf = <int>[];
    for (var i = 0; i < n; i++) {
      final card = cards[placed[i].id]!;
      xs[i] = placed[i].x;
      ys[i] = placed[i].y;
      radii[i] = radiusFor(card.createdAt, now);
      // Prominence runs from 0.45 (mist) to 1; the map spreads it over a wider range of light.
      final prominence = Decay.prominence(
        lastInteractedAt: card.lastInteractedAt,
        isPinned: card.isPinned,
        now: now,
      );
      brightness[i] = ((prominence - 0.4) / 0.6).clamp(0.0, 1.0);
      titles.add(cardTitle(card));
      clusterOf.add(placed[i].cluster);
    }
    final index = {for (var i = 0; i < n; i++) ids[i]: i};

    // Threads: one line per unordered pair and kind.
    final seen = <String>{};
    final ta = <int>[];
    final tb = <int>[];
    final tc = <bool>[];
    for (final e in threads) {
      final a = index[e.a];
      final b = index[e.b];
      if (a == null || b == null || a == b) continue;
      final lo = math.min(a, b);
      final hi = math.max(a, b);
      if (!seen.add('$lo|$hi|${e.contradiction}')) continue;
      ta.add(lo);
      tb.add(hi);
      tc.add(e.contradiction);
    }

    final grid = SpatialGrid.build(xs, ys, cellSize: 48);

    // The skeleton: each star to its nearest neighbor of the same constellation.
    final sa = <int>[];
    final sb = <int>[];
    final skeletonSeen = <int>{};
    for (var i = 0; i < n; i++) {
      for (final j in grid.within(xs[i], ys[i], 60)) {
        if (j == i || clusterOf[j] != clusterOf[i]) continue;
        final lo = math.min(i, j);
        final hi = math.max(i, j);
        if (skeletonSeen.add(lo * n + hi)) {
          sa.add(lo);
          sb.add(hi);
        }
        break;
      }
    }

    final seals = <AstralSeal>[];
    for (final p in people) {
      final stars = [
        for (final id in p.cardIds)
          if (index[id] != null) index[id]!,
      ];
      if (stars.isEmpty) continue;
      var cx = 0.0;
      var cy = 0.0;
      for (final s in stars) {
        cx += xs[s];
        cy += ys[s];
      }
      seals.add(
        AstralSeal(
          id: p.id,
          name: p.name,
          initial: PersonNames.initial(p.name),
          x: cx / stars.length,
          y: cy / stars.length,
          stars: stars,
        ),
      );
    }

    var bounds = layout.bounds;
    // Keep the seals inside the frame too.
    for (final s in seals) {
      bounds = (
        math.min(bounds.$1, s.x - 20),
        math.min(bounds.$2, s.y - 20),
        math.max(bounds.$3, s.x + 20),
        math.max(bounds.$4, s.y + 20),
      );
    }
    return AstralScene._(
      version: layout.version,
      ids: ids,
      titles: titles,
      xs: xs,
      ys: ys,
      radii: radii,
      brightness: brightness,
      clusterOf: clusterOf,
      threadA: Int32List.fromList(ta),
      threadB: Int32List.fromList(tb),
      threadContradiction: tc,
      skeletonA: Int32List.fromList(sa),
      skeletonB: Int32List.fromList(sb),
      seals: seals,
      clusters: layout.clusters,
      bounds: bounds,
      grid: grid,
      fallback: layout.fallback,
    );
  }

  /// A scene with nothing in it.
  factory AstralScene.empty() => AstralScene._(
    version: '',
    ids: const [],
    titles: const [],
    xs: Float64List(0),
    ys: Float64List(0),
    radii: Float64List(0),
    brightness: Float64List(0),
    clusterOf: const [],
    threadA: Int32List(0),
    threadB: Int32List(0),
    threadContradiction: const [],
    skeletonA: Int32List(0),
    skeletonB: Int32List(0),
    seals: const [],
    clusters: const [],
    bounds: (-1, -1, 1, 1),
    grid: SpatialGrid.build(Float64List(0), Float64List(0)),
    fallback: false,
  );

  /// The star under map point ([x], [y]) within [reach] map units, or null.
  int? starAt(double x, double y, double reach) => grid.nearest(x, y, reach);
}
