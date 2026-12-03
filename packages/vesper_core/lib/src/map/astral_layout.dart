import 'dart:math' as math;
import 'dart:typed_data';

/// One memory as the Astral Sea layout sees it (spec 04, task 9.1).
///
/// Only plain values, so the whole input can cross to a worker isolate.
class AstralNodeInput {
  const AstralNodeInput({required this.id, this.vector, this.tags = const []});

  final String id;

  /// The card embedding, or null while the card has none. Any length and scale: the layout
  /// normalizes it and ignores vectors that do not match the vault's most common length.
  final Float32List? vector;

  /// The card's topic tags, which name its constellation and place a card without a vector.
  final List<String> tags;
}

/// Everything the layout needs: the memories and the threads between them.
class AstralLayoutInput {
  const AstralLayoutInput({required this.nodes, this.edges = const [], this.version = ''});

  final List<AstralNodeInput> nodes;

  /// Pairs of card ids joined by a Memory Thread. They pull the two stars together.
  final List<(String, String)> edges;

  /// The vault version the layout is for (the cache key). It is carried through unchanged.
  final String version;
}

/// Where one star sits, in map units.
class AstralPlacement {
  const AstralPlacement(this.id, this.x, this.y, this.cluster);

  final String id;
  final double x;
  final double y;

  /// Index into [AstralLayoutResult.clusters].
  final int cluster;
}

/// A constellation: a group of memories about the same thing.
class AstralCluster {
  const AstralCluster({
    required this.index,
    required this.cx,
    required this.cy,
    required this.radius,
    required this.count,
    required this.label,
  });

  final int index;
  final double cx;
  final double cy;

  /// Radius of the disc its stars are kept in.
  final double radius;
  final int count;

  /// The top tags, most telling first, at most [AstralLayout.labelTags].
  final List<String> label;
}

/// The laid-out map.
class AstralLayoutResult {
  const AstralLayoutResult({
    required this.version,
    required this.nodes,
    required this.clusters,
    required this.fallback,
  });

  final String version;

  /// One placement per input card, ordered by id.
  final List<AstralPlacement> nodes;
  final List<AstralCluster> clusters;

  /// The simple grid layout was used instead of the clustered one.
  final bool fallback;

  /// The smallest box that holds every star and every constellation, as (minX, minY, maxX, maxY).
  (double, double, double, double) get bounds {
    if (nodes.isEmpty) return (-1, -1, 1, 1);
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = -double.infinity;
    var maxY = -double.infinity;
    for (final n in nodes) {
      minX = math.min(minX, n.x);
      minY = math.min(minY, n.y);
      maxX = math.max(maxX, n.x);
      maxY = math.max(maxY, n.y);
    }
    for (final c in clusters) {
      minX = math.min(minX, c.cx - c.radius);
      minY = math.min(minY, c.cy - c.radius);
      maxX = math.max(maxX, c.cx + c.radius);
      maxY = math.max(maxY, c.cy + c.radius);
    }
    return (minX, minY, maxX, maxY);
  }
}

/// The Astral Sea layout (spec 04, Requirement 11, design "Astral Sea").
///
/// 1. Spherical k-means on the embeddings, with `k = round(sqrt(n / 2))` and at most
///    [maxClusters] constellations.
/// 2. Constellation centers on a golden-angle spiral, the largest in the middle, pushed apart until
///    no two discs touch.
/// 3. Inside each constellation the stars sit on a phyllotaxis (sunflower) spiral, the most typical
///    memory in the middle, [starSpacing] apart so no two are nearer than [minStarGap]. Nothing
///    relaxes or moves, so the picture is the same every time and never overlaps.
///
/// Pure and deterministic: the same memories give the same map whatever order they are listed in.
/// The work is written as a [AstralLayoutJob] of small steps, so the web build (no isolates) can
/// run it in 4 ms slices between frames while a mobile build runs it all at once in a worker.
abstract final class AstralLayout {
  static const maxClusters = 12;

  /// The least distance between two stars of one constellation, in map units.
  static const minStarGap = 36.0;

  /// How far apart the spiral puts its stars: the closest pair of a sunflower spiral is 1.546 of
  /// this, so with 24 no two stars are nearer than 37 map units.
  static const starSpacing = 24.0;

  /// The space kept between two constellation discs, room for the label above each one.
  static const discGap = 64.0;
  static const kMeansIterations = 20;
  static const labelTags = 2;

  /// The golden angle, in radians.
  static const goldenAngle = 2.399963229728653;

  /// How many constellations [n] memories with embeddings form.
  static int clusterCount(int n) =>
      n <= 0 ? 0 : math.min(maxClusters, math.max(1, math.sqrt(n / 2).round()));

  /// The radius of a constellation of [count] stars.
  static double radiusFor(int count) => 30 + starSpacing * math.sqrt(count);

  /// Runs the whole layout now.
  static AstralLayoutResult compute(AstralLayoutInput input) {
    final job = start(input);
    job.run(null);
    return job.result;
  }

  /// A layout split into small steps. See [AstralLayoutJob.run].
  static AstralLayoutJob start(AstralLayoutInput input) => AstralLayoutJob._(input);

  /// The simple layout used when the clustered one fails or has no vectors to work with: memories
  /// grouped by their first tag, each group a small grid, the groups in a grid of their own.
  static AstralLayoutResult gridFallback(AstralLayoutInput input) {
    final sorted = [...input.nodes]..sort((a, b) => a.id.compareTo(b.id));
    final groups = <String, List<AstralNodeInput>>{};
    for (final n in sorted) {
      final key = n.tags.isEmpty ? '' : n.tags.first.toLowerCase();
      (groups[key] ??= []).add(n);
    }
    var ordered = groups.entries.toList()
      ..sort((a, b) {
        final bySize = b.value.length.compareTo(a.value.length);
        return bySize != 0 ? bySize : a.key.compareTo(b.key);
      });
    // At most [maxClusters] groups: the smallest ones share the last.
    if (ordered.length > maxClusters) {
      final rest = ordered.sublist(maxClusters - 1);
      final merged = <AstralNodeInput>[for (final e in rest) ...e.value]
        ..sort((a, b) => a.id.compareTo(b.id));
      ordered = [...ordered.sublist(0, maxClusters - 1), MapEntry('', merged)];
    }
    const spacing = 40.0;
    final columnsOfGroups = math.max(1, math.sqrt(ordered.length).ceil());
    final placements = <AstralPlacement>[];
    final clusters = <AstralCluster>[];
    // Each group sits in a cell as wide as the widest group.
    var cell = 0.0;
    for (final e in ordered) {
      final side = math.sqrt(e.value.length).ceil() * spacing;
      cell = math.max(cell, side);
    }
    cell = cell * 1.5 + AstralLayout.discGap + spacing * 2;
    for (final (i, e) in ordered.indexed) {
      final gx = (i % columnsOfGroups) * cell;
      final gy = (i ~/ columnsOfGroups) * cell;
      final columns = math.max(1, math.sqrt(e.value.length).ceil());
      final rows = (e.value.length / columns).ceil();
      final width = (columns - 1) * spacing;
      final height = (rows - 1) * spacing;
      for (final (j, n) in e.value.indexed) {
        placements.add(
          AstralPlacement(
            n.id,
            gx + (j % columns) * spacing - width / 2,
            gy + (j ~/ columns) * spacing - height / 2,
            i,
          ),
        );
      }
      clusters.add(
        AstralCluster(
          index: i,
          cx: gx,
          cy: gy,
          radius: math.sqrt(width * width + height * height) / 2 + spacing,
          count: e.value.length,
          label: e.key.isEmpty ? const [] : [e.key],
        ),
      );
    }
    placements.sort((a, b) => a.id.compareTo(b.id));
    return AstralLayoutResult(
      version: input.version,
      nodes: placements,
      clusters: clusters,
      fallback: true,
    );
  }
}

/// A running Astral Sea layout. Call [run] until it returns true, then read [result].
class AstralLayoutJob {
  AstralLayoutJob._(this._input) {
    _steps = _work().iterator;
  }

  final AstralLayoutInput _input;
  late final Iterator<void> _steps;
  bool _done = false;
  AstralLayoutResult? _result;

  /// Whether the layout has finished.
  bool get done => _done;

  /// The finished layout. Throws a [StateError] before [done].
  AstralLayoutResult get result {
    final r = _result;
    if (r == null) throw StateError('The layout is not finished');
    return r;
  }

  /// Works for about [budget] (all the way to the end for null) and returns whether the layout is
  /// finished. At least one small step always runs, so repeated calls always make progress.
  bool run(Duration? budget) {
    if (_done) return true;
    final clock = budget == null ? null : (Stopwatch()..start());
    while (true) {
      if (!_steps.moveNext()) {
        _done = true;
        return true;
      }
      if (clock != null && clock.elapsed >= budget!) return false;
    }
  }

  /// A small step is one block of at most [_block] stars of one pass.
  static const _block = 64;

  Iterable<void> _work() sync* {
    final sorted = [..._input.nodes]..sort((a, b) => a.id.compareTo(b.id));
    final n = sorted.length;
    if (n == 0) {
      _result = AstralLayoutResult(
        version: _input.version,
        nodes: const [],
        clusters: const [],
        fallback: false,
      );
      return;
    }

    // ---- the vectors that can be compared: the most common length, finite, not all zero
    final byLength = <int, int>{};
    for (final node in sorted) {
      final v = node.vector;
      if (v != null && v.isNotEmpty) byLength[v.length] = (byLength[v.length] ?? 0) + 1;
    }
    var dims = 0;
    var best = 0;
    for (final e in byLength.entries) {
      if (e.value > best || (e.value == best && e.key < dims)) {
        best = e.value;
        dims = e.key;
      }
    }
    final withVector = <int>[]; // indexes into [sorted]
    final unit = <Float32List>[]; // normalized vectors, parallel to [withVector]
    if (dims > 0) {
      for (var i = 0; i < n; i++) {
        final v = sorted[i].vector;
        if (v == null || v.length != dims) continue;
        var sum = 0.0;
        var finite = true;
        for (final x in v) {
          if (!x.isFinite) {
            finite = false;
            break;
          }
          sum += x * x;
        }
        if (!finite || sum == 0) continue;
        final inv = 1 / math.sqrt(sum);
        final u = Float32List(dims);
        for (var d = 0; d < dims; d++) {
          u[d] = v[d] * inv;
        }
        withVector.add(i);
        unit.add(u);
        if (withVector.length % _block == 0) yield null;
      }
    }
    if (withVector.isEmpty) {
      // Nothing to cluster by: the grid layout is the honest answer.
      _result = AstralLayout.gridFallback(_input);
      return;
    }

    // ---- spherical k-means
    final m = withVector.length;
    final k = AstralLayout.clusterCount(m);
    final centroids = <Float32List>[];
    final assign = List<int>.filled(m, 0);

    double dot(Float32List a, Float32List b) {
      var s = 0.0;
      for (var d = 0; d < a.length; d++) {
        s += a[d] * b[d];
      }
      return s;
    }

    // Farthest-point start: the first memory by id, then each time the one least like any chosen.
    centroids.add(Float32List.fromList(unit[0]));
    final nearest = List<double>.filled(m, -2);
    while (centroids.length < k) {
      final last = centroids.last;
      var pick = 0;
      var pickSim = 2.0;
      for (var i = 0; i < m; i++) {
        final s = dot(unit[i], last);
        if (s > nearest[i]) nearest[i] = s;
        if (nearest[i] < pickSim) {
          pickSim = nearest[i];
          pick = i;
        }
        if (i % _block == _block - 1) yield null;
      }
      centroids.add(Float32List.fromList(unit[pick]));
    }

    for (var iteration = 0; iteration < AstralLayout.kMeansIterations; iteration++) {
      var changed = false;
      for (var i = 0; i < m; i++) {
        var bestC = 0;
        var bestS = -2.0;
        for (var c = 0; c < centroids.length; c++) {
          final s = dot(unit[i], centroids[c]);
          if (s > bestS) {
            bestS = s;
            bestC = c;
          }
        }
        if (assign[i] != bestC) {
          assign[i] = bestC;
          changed = true;
        }
        if (i % _block == _block - 1) yield null;
      }
      if (!changed) break;
      final sums = [for (var c = 0; c < centroids.length; c++) Float32List(dims)];
      final counts = List<int>.filled(centroids.length, 0);
      for (var i = 0; i < m; i++) {
        final s = sums[assign[i]];
        for (var d = 0; d < dims; d++) {
          s[d] += unit[i][d];
        }
        counts[assign[i]]++;
      }
      for (var c = 0; c < centroids.length; c++) {
        if (counts[c] == 0) continue; // an empty constellation keeps its old center
        var len = 0.0;
        for (final x in sums[c]) {
          len += x * x;
        }
        if (len == 0) continue;
        final inv = 1 / math.sqrt(len);
        for (var d = 0; d < dims; d++) {
          centroids[c][d] = sums[c][d] * inv;
        }
      }
      yield null;
    }

    // ---- members per constellation (indexes into [sorted]), empty ones dropped
    final memberVectors = <int, Float32List>{};
    final byCluster = <List<int>>[for (var c = 0; c < centroids.length; c++) <int>[]];
    for (var i = 0; i < m; i++) {
      byCluster[assign[i]].add(withVector[i]);
      memberVectors[withVector[i]] = unit[i];
    }
    final groups = <List<int>>[];
    final groupCentroid = <Float32List>[];
    for (var c = 0; c < byCluster.length; c++) {
      if (byCluster[c].isEmpty) continue;
      groups.add(byCluster[c]);
      groupCentroid.add(centroids[c]);
    }

    // Memories without a usable vector join the constellation that shares most of their tags.
    Map<String, int> tagsOf(List<int> g) {
      final counts = <String, int>{};
      for (final i in g) {
        for (final t in sorted[i].tags) {
          final key = t.toLowerCase().trim();
          if (key.isNotEmpty) counts[key] = (counts[key] ?? 0) + 1;
        }
      }
      return counts;
    }

    final tagCounts = [for (final g in groups) tagsOf(g)];
    for (var i = 0; i < n; i++) {
      if (memberVectors.containsKey(i)) continue;
      var bestG = 0;
      var bestScore = -1;
      for (var g = 0; g < groups.length; g++) {
        var score = 0;
        for (final t in sorted[i].tags) {
          score += tagCounts[g][t.toLowerCase().trim()] ?? 0;
        }
        // Ties go to the smaller constellation, then the earlier one.
        if (score > bestScore || (score == bestScore && groups[g].length < groups[bestG].length)) {
          bestScore = score;
          bestG = g;
        }
      }
      groups[bestG].add(i);
    }
    for (final g in groups) {
      g.sort();
    }
    // Largest first, ties by the first id, so the order never depends on the input order.
    final order = List<int>.generate(groups.length, (g) => g)
      ..sort((a, b) {
        final bySize = groups[b].length.compareTo(groups[a].length);
        return bySize != 0 ? bySize : groups[a].first.compareTo(groups[b].first);
      });
    final ranked = [for (final g in order) groups[g]];
    final rankedCentroid = [for (final g in order) groupCentroid[g]];
    yield null;

    // ---- centers on a golden-angle spiral, spread until no two discs touch
    final radii = [for (final g in ranked) AstralLayout.radiusFor(g.length)];
    List<(double, double)> spiral(double spacing) => [
      for (var c = 0; c < ranked.length; c++)
        (
          c == 0 ? 0.0 : spacing * math.sqrt(c) * math.cos(c * AstralLayout.goldenAngle),
          c == 0 ? 0.0 : spacing * math.sqrt(c) * math.sin(c * AstralLayout.goldenAngle),
        ),
    ];
    bool apart(List<(double, double)> p) {
      for (var a = 0; a < p.length; a++) {
        for (var b = a + 1; b < p.length; b++) {
          final dx = p[a].$1 - p[b].$1;
          final dy = p[a].$2 - p[b].$2;
          final least = radii[a] + radii[b] + AstralLayout.discGap;
          if (math.sqrt(dx * dx + dy * dy) < least) return false;
        }
      }
      return true;
    }

    var spacing = radii.first * 0.9;
    var centers = spiral(spacing);
    for (var guard = 0; guard < 200 && !apart(centers); guard++) {
      spacing *= 1.04;
      centers = spiral(spacing);
    }
    yield null;

    // ---- the stars of each constellation
    final placements = <AstralPlacement>[];
    final clusters = <AstralCluster>[];
    for (var c = 0; c < ranked.length; c++) {
      final ids = ranked[c];
      final radius = radii[c];
      final centroid = rankedCentroid[c];

      // Most typical first: they start in the middle.
      final typical = <int, double>{
        for (final i in ids) i: memberVectors[i] == null ? -1.0 : dot(memberVectors[i]!, centroid),
      };
      final line = [...ids]
        ..sort((a, b) {
          final byTypical = typical[b]!.compareTo(typical[a]!);
          return byTypical != 0 ? byTypical : a.compareTo(b);
        });
      final count = line.length;
      final x = Float64List(count);
      final y = Float64List(count);
      for (var j = 0; j < count; j++) {
        // Phyllotaxis: a sunflower spiral, the most typical memory in the middle. No two stars are
        // ever closer than [AstralLayout.minStarGap], and the same memories always land in the
        // same places.
        final r = AstralLayout.starSpacing * math.sqrt(j + 0.5);
        final a = j * AstralLayout.goldenAngle;
        x[j] = r * math.cos(a);
        y[j] = r * math.sin(a);
        if (j % _block == _block - 1) yield null;
      }
      yield null;
      final cx = centers[c].$1;
      final cy = centers[c].$2;
      for (var j = 0; j < count; j++) {
        placements.add(AstralPlacement(sorted[line[j]].id, cx + x[j], cy + y[j], c));
      }
      clusters.add(
        AstralCluster(index: c, cx: cx, cy: cy, radius: radius, count: count, label: const []),
      );
    }

    // ---- labels: tags that tell a constellation from the others
    final perCluster = [for (final g in ranked) tagsOf(g)];
    final labelled = <AstralCluster>[];
    for (var c = 0; c < clusters.length; c++) {
      final scored = <(String, double)>[];
      for (final e in perCluster[c].entries) {
        if (e.key.isEmpty || e.value == 0) continue;
        var elsewhere = 0;
        for (var o = 0; o < perCluster.length; o++) {
          if (o != c && (perCluster[o][e.key] ?? 0) > 0) elsewhere++;
        }
        scored.add((e.key, e.value / (1 + elsewhere)));
      }
      scored.sort((a, b) {
        final byScore = b.$2.compareTo(a.$2);
        return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
      });
      final old = clusters[c];
      labelled.add(
        AstralCluster(
          index: old.index,
          cx: old.cx,
          cy: old.cy,
          radius: old.radius,
          count: old.count,
          label: [for (final s in scored.take(AstralLayout.labelTags)) s.$1],
        ),
      );
    }

    placements.sort((a, b) => a.id.compareTo(b.id));
    _result = AstralLayoutResult(
      version: _input.version,
      nodes: placements,
      clusters: labelled,
      fallback: false,
    );
  }
}
