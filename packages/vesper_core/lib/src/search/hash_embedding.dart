import 'dart:math' as math;

import '../model/memory_card.dart';

/// A tiny, deterministic, offline text embedding: a hashed bag of words.
///
/// It is what the Guest Vault ships with (spec 01, "v0") and what local search can use
/// when the backend quota is exhausted (NFR-04). It is not semantic: it matches shared
/// words, which is enough for related-memory lookups on a small vault. Spec 02 replaces
/// the seed vectors with Titan V2 embeddings; the card format does not change because
/// every embedding carries its `model` and `dims`.
abstract final class HashEmbedding {
  static const model = 'vesper-hash-bow-v0';
  static const dims = 256;

  static const _stopwords = {
    'the',
    'and',
    'for',
    'with',
    'that',
    'this',
    'from',
    'are',
    'was',
    'were',
    'have',
    'has',
    'had',
    'but',
    'not',
    'you',
    'your',
    'its',
    'our',
    'out',
    'into',
    'then',
    'than',
    'there',
    'their',
    'what',
    'when',
    'which',
    'will',
    'would',
    'about',
    'just',
    'been',
    'also',
    'them',
    'they',
    'she',
    'her',
    'his',
    'him',
    'who',
    'how',
    'all',
    'can',
    'could',
    'should',
    'some',
    'one',
    'two',
    'any',
    'too',
    'very',
    'over',
  };

  /// Lowercase words of at least three letters, without stopwords.
  static List<String> tokenize(String text) => [
    for (final m in RegExp(r"[a-z0-9']+").allMatches(text.toLowerCase()))
      if (m.group(0)!.length >= 3 && !_stopwords.contains(m.group(0))) m.group(0)!,
  ];

  static int _fnv(String s) {
    var hash = 0x811c9dc5;
    for (final unit in s.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  /// A unit-length vector of [dims] components. The empty text gives the zero vector.
  static List<double> embed(String text) {
    final v = List<double>.filled(dims, 0);
    final counts = <String, int>{};
    for (final token in tokenize(text)) {
      counts[token] = (counts[token] ?? 0) + 1;
    }
    for (final MapEntry(key: token, value: count) in counts.entries) {
      final h = _fnv(token);
      // The sign comes from a second bit so unrelated words tend to cancel.
      final sign = (h >> 16).isEven ? 1.0 : -1.0;
      v[h % dims] += sign * (1 + math.log(count));
    }
    var norm = 0.0;
    for (final x in v) {
      norm += x * x;
    }
    if (norm == 0) return v;
    final inv = 1 / math.sqrt(norm);
    return [for (final x in v) double.parse((x * inv).toStringAsFixed(4))];
  }

  static Embedding forText(String text) => Embedding(model: model, dims: dims, vector: embed(text));

  /// Cosine similarity in [-1, 1]; 0 when either vector is zero.
  static double cosine(List<double> a, List<double> b) {
    var dot = 0.0;
    var na = 0.0;
    var nb = 0.0;
    for (var i = 0; i < a.length && i < b.length; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }
    if (na == 0 || nb == 0) return 0;
    return dot / (math.sqrt(na) * math.sqrt(nb));
  }
}
