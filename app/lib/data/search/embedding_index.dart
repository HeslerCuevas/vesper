import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../db/vesper_database.dart';
import 'embedding_matrix.dart';

/// The embeddings of the vault as in-memory matrices, one per vector space (model and size),
/// kept in sync with the `embeddings` table (spec 04, task 2.2).
///
/// A matrix is built the first time a space is asked for. After that the index listens to
/// the database: any write to `embeddings` or `cards` (an insert, a re-digestion, or a
/// delete, including the cascade of an expiry) marks it stale, and the next [matrixFor]
/// reconciles the matrix with the table before answering. Only vectors that changed are
/// copied.
class EmbeddingIndex {
  EmbeddingIndex(this._db);

  final VesperDatabase _db;
  final Map<String, EmbeddingMatrix> _spaces = {};
  StreamSubscription<void>? _watch;
  bool _stale = true;
  Future<void>? _syncing;

  static String spaceKey(String model, int dims) => '$model/$dims';

  void _listen() {
    _watch ??= _db
        .customSelect('SELECT 1', readsFrom: {_db.embeddings, _db.cards})
        .watch()
        .listen((_) => _stale = true);
  }

  /// The matrix for vectors of [model] and [dims], up to date with the database.
  Future<EmbeddingMatrix> matrixFor(String model, int dims) async {
    _listen();
    final key = spaceKey(model, dims);
    final fresh = !_spaces.containsKey(key);
    final matrix = _spaces.putIfAbsent(key, () => EmbeddingMatrix(dims));
    if (fresh || _stale) {
      // One reconciliation at a time; later callers wait for it and then re-check.
      while (_syncing != null) {
        await _syncing;
      }
      final running = _reconcileAll();
      _syncing = running;
      try {
        await running;
      } finally {
        _syncing = null;
      }
    }
    return matrix;
  }

  /// How many vectors the matrix of a space holds right now, without reconciling.
  int sizeOf(String model, int dims) => _spaces[spaceKey(model, dims)]?.length ?? 0;

  Future<void> _reconcileAll() async {
    _stale = false;
    for (final entry in _spaces.entries.toList()) {
      final parts = entry.key.split('/');
      final dims = int.parse(parts.last);
      final model = parts.sublist(0, parts.length - 1).join('/');
      await _reconcile(model, dims, entry.value);
    }
  }

  Future<void> _reconcile(String model, int dims, EmbeddingMatrix matrix) async {
    final rows = await (_db.select(
      _db.embeddings,
    )..where((e) => e.model.equals(model) & e.dims.equals(dims))).get();
    final present = <String>{};
    for (final row in rows) {
      present.add(row.cardId);
      final stored = row.vector;
      if (matrix.contains(row.cardId) && _same(matrix, row.cardId, stored)) continue;
      matrix.put(row.cardId, stored);
    }
    for (final id in matrix.ids) {
      if (!present.contains(id)) matrix.remove(id);
    }
  }

  /// Whether the matrix already holds (the normalized form of) [stored] for [cardId].
  static bool _same(EmbeddingMatrix matrix, String cardId, Float32List stored) {
    final current = matrix.vectorOf(cardId);
    if (current == null || current.length != stored.length) return false;
    var sum = 0.0;
    for (final x in stored) {
      sum += x * x;
    }
    if (sum == 0) return false;
    final inv = 1 / math.sqrt(sum);
    for (var i = 0; i < stored.length; i++) {
      if ((current[i] - stored[i] * inv).abs() > 1e-6) return false;
    }
    return true;
  }

  Future<void> dispose() async {
    await _watch?.cancel();
    _watch = null;
  }
}
