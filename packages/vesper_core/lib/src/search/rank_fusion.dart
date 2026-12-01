/// One ranked list from a search source: ids best first.
class RankedList {
  const RankedList({required this.source, required this.weight, required this.ids});

  final String source;
  final double weight;
  final List<String> ids;
}

/// A fused search result.
class FusedResult {
  const FusedResult({required this.id, required this.score, required this.ranks});

  final String id;

  /// In [0, 1].
  final double score;

  /// The 1-based rank in each source that returned the card, by source name.
  final Map<String, int> ranks;
}

/// Reciprocal Rank Fusion (spec 04 design, "Fusion").
///
/// `RRF(card) = sum over sources of weight / (k + rank)`, `k = 60`, rank starting at 1,
/// divided by the largest value any card could reach (rank 1 in every source), so scores
/// stay in [0, 1]. Ties break by `createdAt` newest first, then by id, so the order does not
/// depend on the order cards or lists arrive in (PBT P10).
abstract final class RankFusion {
  static const k = 60;

  /// Suggested source weights: lexical 1.0, semantic 1.0, structured 0.8.
  static const lexicalWeight = 1.0;
  static const semanticWeight = 1.0;
  static const structuredWeight = 0.8;

  static List<FusedResult> fuse(
    List<RankedList> lists, {
    required DateTime Function(String id) createdAt,
  }) {
    // Contributions are summed in sorted order, so the result never depends on the order
    // the lists were given in.
    final parts = <String, List<double>>{};
    final ranks = <String, Map<String, int>>{};
    final ceilings = <double>[];
    for (final list in lists) {
      // A source that found nothing neither adds to a card's score nor lowers the ceiling.
      if (list.weight <= 0 || list.ids.isEmpty) continue;
      ceilings.add(list.weight / (k + 1));
      final seen = <String>{};
      var rank = 0;
      for (final id in list.ids) {
        if (!seen.add(id)) continue; // a repeated id counts once, at its best rank
        rank++;
        (parts[id] ??= []).add(list.weight / (k + rank));
        (ranks[id] ??= {})[list.source] = rank;
      }
    }
    if (parts.isEmpty) return const [];

    double sum(List<double> values) {
      final sorted = [...values]..sort();
      return sorted.fold(0.0, (a, b) => a + b);
    }

    final maxAttainable = sum(ceilings);
    final out = [
      for (final e in parts.entries)
        FusedResult(
          id: e.key,
          score: (sum(e.value) / maxAttainable).clamp(0.0, 1.0).toDouble(),
          ranks: ranks[e.key]!,
        ),
    ];
    out.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byTime = createdAt(b.id).compareTo(createdAt(a.id));
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
    return out;
  }
}
