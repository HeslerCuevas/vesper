import 'dart:async';
import 'dart:collection';

import 'package:vesper_core/vesper_core.dart';

import 'embedding_index.dart';
import 'embedding_matrix.dart';

/// Turns a text into an embedding. The real one calls `POST /v1/embed`.
typedef QueryEmbedder = Future<Embedding> Function(String text);

/// Cosine search over the embedding index (spec 04, task 2.2).
///
/// The query embedding comes from the backend, is remembered by query string for the session,
/// and is given 1.5 seconds. When the backend is missing, slow, over quota or offline the
/// search returns `null` and the caller keeps its lexical and structured results: no error
/// is ever shown (Requirement 1.4).
class SemanticSearch {
  SemanticSearch({
    required this.index,
    required this.embedder,
    this.timeout = const Duration(milliseconds: 1500),
    this.minSimilarity = 0.2,
    this.limit = 30,
    this.memoSize = 64,
  });

  final EmbeddingIndex index;

  /// Null when the build has no backend.
  final QueryEmbedder? embedder;
  final Duration timeout;

  /// Cosine below this is noise, not a related memory.
  final double minSimilarity;
  final int limit;
  final int memoSize;

  // Insertion-ordered, so the oldest entry is the first key. Holds the future itself, so a
  // second request for the same text while the first is in flight shares it.
  final LinkedHashMap<String, Future<Embedding>> _memo = LinkedHashMap();

  /// Whether a backend is configured.
  bool get available => embedder != null;

  /// Memoized query strings, for tests.
  int get memoLength => _memo.length;

  Future<Embedding> _embed(String text) {
    final key = text.trim().toLowerCase();
    final known = _memo.remove(key);
    if (known != null) {
      _memo[key] = known; // most recently used
      return known;
    }
    final future = embedder!(text);
    _memo[key] = future;
    // A failure is not remembered, so the next attempt can succeed.
    unawaited(
      future.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_memo[key], future)) _memo.remove(key);
        },
      ),
    );
    while (_memo.length > memoSize) {
      _memo.remove(_memo.keys.first);
    }
    return future;
  }

  /// The cards most similar to [text], best first, or null when no semantic answer is
  /// available. [accept] drops cards the hard filters refuse before they take a slot.
  Future<List<SemanticHit>?> search(String text, {bool Function(String cardId)? accept}) async {
    if (embedder == null || text.trim().isEmpty) return null;
    final Embedding query;
    try {
      query = await _embed(text).timeout(timeout);
    } on Object {
      return null; // timeout, offline, quota, malformed: lexical results stand alone
    }
    final EmbeddingMatrix matrix;
    try {
      matrix = await index.matrixFor(query.model, query.dims);
    } on Object {
      return null;
    }
    return matrix.topK(query.vector, k: limit, minSimilarity: minSimilarity, accept: accept);
  }
}
