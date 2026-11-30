import 'dart:math' as math;
import 'dart:typed_data';

/// A uniform grid over points, for hit testing the stars of the Astral Sea (spec 04, task 9.2).
///
/// Each point lives in the one cell that holds it. A query looks at the cells its circle touches,
/// so finding the star under a finger costs a handful of cells instead of 1,000 distance checks.
class SpatialGrid {
  SpatialGrid._(this._xs, this._ys, this.cellSize, this._cells);

  /// Builds a grid over the points `(xs[i], ys[i])`. [cellSize] should be about the largest radius
  /// that will be queried: a query then touches at most four cells.
  factory SpatialGrid.build(Float64List xs, Float64List ys, {double cellSize = 48}) {
    assert(xs.length == ys.length);
    assert(cellSize > 0);
    final cells = <int, List<int>>{};
    for (var i = 0; i < xs.length; i++) {
      if (!xs[i].isFinite || !ys[i].isFinite) continue;
      (cells[_key(_cell(xs[i], cellSize), _cell(ys[i], cellSize))] ??= []).add(i);
    }
    return SpatialGrid._(xs, ys, cellSize, cells);
  }

  final Float64List _xs;
  final Float64List _ys;
  final double cellSize;
  final Map<int, List<int>> _cells;

  /// How many points the grid was built over.
  int get length => _xs.length;

  static int _cell(double v, double size) => (v / size).floor();

  // Cell coordinates are small; 2^26 per axis is far more than the map ever spans.
  static int _key(int cx, int cy) => (cx + 0x2000000) * 0x4000000 + (cy + 0x2000000);

  /// The indexes of every point within [radius] of ([x], [y]), nearest first (ties by index).
  List<int> within(double x, double y, double radius) {
    if (!x.isFinite || !y.isFinite || !(radius >= 0)) return const [];
    final hits = <(double, int)>[];
    final r2 = radius * radius;
    final x0 = _cell(x - radius, cellSize);
    final x1 = _cell(x + radius, cellSize);
    final y0 = _cell(y - radius, cellSize);
    final y1 = _cell(y + radius, cellSize);
    for (var cx = x0; cx <= x1; cx++) {
      for (var cy = y0; cy <= y1; cy++) {
        final bucket = _cells[_key(cx, cy)];
        if (bucket == null) continue;
        for (final i in bucket) {
          final dx = _xs[i] - x;
          final dy = _ys[i] - y;
          final d2 = dx * dx + dy * dy;
          if (d2 <= r2) hits.add((d2, i));
        }
      }
    }
    hits.sort((a, b) {
      final byDistance = a.$1.compareTo(b.$1);
      return byDistance != 0 ? byDistance : a.$2.compareTo(b.$2);
    });
    return [for (final h in hits) h.$2];
  }

  /// The index of the point nearest to ([x], [y]) within [radius], or null.
  int? nearest(double x, double y, double radius) {
    final all = within(x, y, radius);
    return all.isEmpty ? null : all.first;
  }

  /// The number of cells in use.
  int get occupiedCells => _cells.length;

  /// The largest number of points in one cell: a sign of a map that is far too dense.
  int get busiestCell => _cells.values.fold(0, (m, c) => math.max(m, c.length));
}
