import 'dart:math' as math;
import 'dart:typed_data';

/// One card ranked by similarity to a query vector.
class SemanticHit {
  const SemanticHit(this.cardId, this.similarity);

  final String cardId;

  /// Cosine similarity in [-1, 1].
  final double similarity;
}

/// Every embedding of one vector space (one model and size) in one contiguous
/// `Float32List`, L2-normalized, so a dot product is a cosine (spec 04 design, "Semantic").
///
/// 1,000 rows of 512 floats is 2 MB and a full scan is about 2 ms on a native build.
/// Removing a row moves the last row into its place, so every operation is O(dims).
class EmbeddingMatrix {
  EmbeddingMatrix(this.dims, {int initialRows = 64})
    : assert(dims > 0),
      _data = Float32List(dims * math.max(1, initialRows));

  final int dims;
  Float32List _data;
  final List<String> _ids = [];
  final Map<String, int> _row = {};

  int get length => _ids.length;

  bool contains(String cardId) => _row.containsKey(cardId);

  /// The card ids, in row order.
  List<String> get ids => List.unmodifiable(_ids);

  /// Adds or replaces a vector. It is copied and normalized. A vector of the wrong size,
  /// with a non-finite component, or of zero length cannot be compared and is dropped (the
  /// card is removed if it was there). Returns whether the card is in the matrix afterwards.
  bool put(String cardId, List<double> vector) {
    if (vector.length != dims) {
      remove(cardId);
      return false;
    }
    var sum = 0.0;
    for (final x in vector) {
      if (!x.isFinite) {
        remove(cardId);
        return false;
      }
      sum += x * x;
    }
    if (sum == 0) {
      remove(cardId);
      return false;
    }
    final inv = 1 / math.sqrt(sum);
    var row = _row[cardId];
    if (row == null) {
      row = _ids.length;
      if ((row + 1) * dims > _data.length) {
        final grown = Float32List(_data.length * 2);
        grown.setRange(0, _data.length, _data);
        _data = grown;
      }
      _ids.add(cardId);
      _row[cardId] = row;
    }
    final base = row * dims;
    for (var i = 0; i < dims; i++) {
      _data[base + i] = vector[i] * inv;
    }
    return true;
  }

  /// Removes a card. Returns whether it was there.
  bool remove(String cardId) {
    final row = _row.remove(cardId);
    if (row == null) return false;
    final last = _ids.length - 1;
    if (row != last) {
      final movedId = _ids[last];
      _data.setRange(row * dims, (row + 1) * dims, _data, last * dims);
      _ids[row] = movedId;
      _row[movedId] = row;
    }
    _ids.removeLast();
    return true;
  }

  /// A copy of the normalized vector of [cardId], or null.
  Float32List? vectorOf(String cardId) {
    final row = _row[cardId];
    if (row == null) return null;
    return Float32List.fromList(_data.sublist(row * dims, (row + 1) * dims));
  }

  /// The [k] rows most similar to [query] (any length is normalized; a wrong size or a
  /// zero vector gives nothing), best first, ties by id so the order is stable. Rows below
  /// [minSimilarity] and rows [accept] refuses are left out.
  List<SemanticHit> topK(
    List<double> query, {
    int k = 30,
    double minSimilarity = 0.0,
    bool Function(String cardId)? accept,
  }) {
    if (query.length != dims || _ids.isEmpty || k <= 0) return const [];
    var sum = 0.0;
    for (final x in query) {
      if (!x.isFinite) return const [];
      sum += x * x;
    }
    if (sum == 0) return const [];
    final inv = 1 / math.sqrt(sum);
    final q = Float32List(dims);
    for (var i = 0; i < dims; i++) {
      q[i] = query[i] * inv;
    }

    final hits = <SemanticHit>[];
    final data = _data;
    for (var row = 0; row < _ids.length; row++) {
      final base = row * dims;
      var dot = 0.0;
      for (var i = 0; i < dims; i++) {
        dot += data[base + i] * q[i];
      }
      if (dot < minSimilarity) continue;
      final id = _ids[row];
      if (accept != null && !accept(id)) continue;
      hits.add(SemanticHit(id, dot));
    }
    hits.sort((a, b) {
      final bySimilarity = b.similarity.compareTo(a.similarity);
      return bySimilarity != 0 ? bySimilarity : a.cardId.compareTo(b.cardId);
    });
    return hits.length > k ? hits.sublist(0, k) : hits;
  }
}
