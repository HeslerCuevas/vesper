import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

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

/// What the map is looking at closely: one memory star or one person's seal. Its direct
/// connections are drawn as arcs and everything unrelated dims.
@immutable
class AstralFocus {
  const AstralFocus.star(int index) : star = index, seal = null;
  const AstralFocus.seal(int index) : star = null, seal = index;

  final int? star;
  final int? seal;

  @override
  bool operator ==(Object other) =>
      other is AstralFocus && other.star == star && other.seal == seal;

  @override
  int get hashCode => Object.hash(star, seal);
}

/// A wax-seal node: a dossier placed near the memories that mention the person.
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
    required this.seals,
    required this.neighbors,
    required this.sealsOfStar,
    required this.primary,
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
  final List<AstralSeal> seals;

  /// For each star, the stars it shares a Memory Thread with.
  final List<List<int>> neighbors;

  /// For each star, the seals of the people it mentions.
  final List<List<int>> sealsOfStar;

  /// Pinned memories, and the most typical memory of each constellation: a little bigger, with a
  /// short caption.
  final List<bool> primary;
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
    final neighbors = [for (var i = 0; i < n; i++) <int>[]];
    for (var i = 0; i < ta.length; i++) {
      if (!neighbors[ta[i]].contains(tb[i])) neighbors[ta[i]].add(tb[i]);
      if (!neighbors[tb[i]].contains(ta[i])) neighbors[tb[i]].add(ta[i]);
    }

    final grid = SpatialGrid.build(xs, ys, cellSize: 48);

    // Primary memories: pinned ones, and the star nearest the middle of each constellation.
    final primary = List<bool>.filled(n, false);
    for (var i = 0; i < n; i++) {
      if (cards[ids[i]]!.isPinned) primary[i] = true;
    }
    for (var c = 0; c < layout.clusters.length; c++) {
      final cl = layout.clusters[c];
      var best = -1;
      var bestDistance = double.infinity;
      for (var i = 0; i < n; i++) {
        if (clusterOf[i] != c) continue;
        final d = math.pow(xs[i] - cl.cx, 2) + math.pow(ys[i] - cl.cy, 2);
        if (d < bestDistance) {
          bestDistance = d.toDouble();
          best = i;
        }
      }
      if (best >= 0) primary[best] = true;
    }

    final seals = <AstralSeal>[];
    final sealsOfStar = [for (var i = 0; i < n; i++) <int>[]];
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
      // The seal sits near the memories that mention the person, on a free spot.
      final spot = _freeSpot(grid, seals, layout.clusters, cx / stars.length, cy / stars.length);
      for (final s in stars) {
        sealsOfStar[s].add(seals.length);
      }
      seals.add(
        AstralSeal(
          id: p.id,
          name: p.name,
          initial: PersonNames.initial(p.name),
          x: spot.dx,
          y: spot.dy,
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
      seals: seals,
      neighbors: neighbors,
      sealsOfStar: sealsOfStar,
      primary: primary,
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
    seals: const [],
    neighbors: const [],
    sealsOfStar: const [],
    primary: const [],
    clusters: const [],
    bounds: (-1, -1, 1, 1),
    grid: SpatialGrid.build(Float64List(0), Float64List(0)),
    fallback: false,
  );

  /// The nearest place to ([x], [y]) where a seal does not sit on a star or on another seal.
  /// Searched on a widening spiral, so the same people always get the same places.
  static Offset _freeSpot(
    SpatialGrid grid,
    List<AstralSeal> placed,
    List<AstralCluster> clusters,
    double x,
    double y,
  ) {
    const clearance = 28.0;
    const apart = 44.0;
    for (var k = 0; k < 600; k++) {
      final r = k == 0 ? 0.0 : 12 * math.sqrt(k);
      final a = k * AstralLayout.goldenAngle;
      final px = x + r * math.cos(a);
      final py = y + r * math.sin(a);
      if (grid.within(px, py, clearance).isNotEmpty) continue;
      // Not under a constellation's badge, which sits just above its top edge.
      if (clusters.any(
        (c) => (px - c.cx).abs() < 110 && py > c.cy - c.radius - 90 && py < c.cy - c.radius + 10,
      )) {
        continue;
      }
      if (placed.any((s) => math.pow(s.x - px, 2) + math.pow(s.y - py, 2) < apart * apart)) {
        continue;
      }
      return Offset(px, py);
    }
    return Offset(x, y);
  }

  /// The name of constellation [c] for a badge or a pill: its most telling tag in sentence case, or
  /// a plain word when it has none.
  String clusterName(int c) {
    final words = clusters[c].label;
    if (words.isEmpty) return 'Memories';
    return sentenceCase(words.first);
  }

  /// The indexes of the stars in constellation [c].
  List<int> starsOf(int c) => [
    for (var i = 0; i < ids.length; i++)
      if (clusterOf[i] == c) i,
  ];

  /// The box of constellation [c]: its disc, in map units.
  Rect clusterRect(int c) {
    final cl = clusters[c];
    return Rect.fromCircle(center: Offset(cl.cx, cl.cy), radius: cl.radius);
  }

  /// [clusterRect] as (minX, minY, maxX, maxY).
  (double, double, double, double) clusterBounds(int c) {
    final r = clusterRect(c);
    return (r.left, r.top, r.right, r.bottom);
  }

  /// The whole map as a rectangle.
  Rect get boundsRect => Rect.fromLTRB(bounds.$1, bounds.$2, bounds.$3, bounds.$4);

  /// Every star that [focus] reaches directly, and the focus itself. These stay lit.
  Set<int> litStars(AstralFocus focus) {
    final star = focus.star;
    if (star != null) return {star, ...neighbors[star]};
    final seal = focus.seal;
    if (seal != null && seal >= 0 && seal < seals.length) return {...seals[seal].stars};
    return const {};
  }

  /// The seals [focus] reaches directly, and the focus itself when it is a seal.
  Set<int> litSeals(AstralFocus focus) {
    final star = focus.star;
    if (star != null) return {...sealsOfStar[star]};
    final seal = focus.seal;
    return seal == null ? const {} : {seal};
  }

  /// The first two words of [title], for the caption under a primary star.
  static String shortCaption(String title) {
    final words = title.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length <= 2) return words.join(' ');
    return '${words.take(2).join(' ')}...';
  }

  /// The star under map point ([x], [y]) within [reach] map units, or null.
  int? starAt(double x, double y, double reach) => grid.nearest(x, y, reach);
}
