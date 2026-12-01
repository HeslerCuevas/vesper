import 'package:vesper_core/vesper_core.dart';

import '../../data/search/embedding_matrix.dart';
import '../../data/search/lexical_search.dart';

/// The part of a search that needs no network: full-text, structured and filter-only results
/// (spec 04 design, "Search pipeline"). The search screen merges semantic results into it
/// later, and the Summon palette uses it as it is.
class InstantSearch {
  const InstantSearch({required this.lexical, required this.structured, required this.filterOnly});

  /// Full-text hits by card id, best first.
  final Map<String, LexicalHit> lexical;

  /// Cards scored by mood, color, layout, weather, day part and place, best first.
  final List<ScoredCard> structured;

  /// Cards that pass the hard filters of a query that has nothing else to rank by, newest
  /// first ("voice notes", "yesterday").
  final List<MemoryCard> filterOnly;

  /// Reads [plan] against [cards]. A failing full-text query is an empty one: search never
  /// shows an error screen.
  static Future<InstantSearch> run({
    required LexicalSearch lexicalSearch,
    required QueryPlan plan,
    required List<MemoryCard> cards,
    int limit = 60,
  }) async {
    final byId = {for (final c in cards) c.id: c};
    final lexical = <String, LexicalHit>{};
    if (LexicalSearch.canSearch(plan)) {
      try {
        for (final hit in await lexicalSearch.search(plan, limit: limit)) {
          final card = byId[hit.cardId];
          if (card != null && HardFilters.accepts(card, plan)) lexical[hit.cardId] = hit;
        }
      } on Object {
        // Left empty on purpose.
      }
    }
    final filterOnly = !plan.hasText && !plan.hasSoftSignals && plan.hasHardFilters
        ? HardFilters.filter(cards, plan)
        : const <MemoryCard>[];
    return InstantSearch(
      lexical: lexical,
      structured: StructuredScorer.rank(plan, cards),
      filterOnly: filterOnly,
    );
  }

  /// The ranked lists to fuse: the three local sources, and the semantic one when it is in.
  List<RankedList> lists([List<SemanticHit>? semantic]) => [
    RankedList(source: 'lexical', weight: RankFusion.lexicalWeight, ids: lexical.keys.toList()),
    RankedList(
      source: 'structured',
      weight: RankFusion.structuredWeight,
      ids: [for (final s in structured) s.card.id],
    ),
    RankedList(
      source: 'filter',
      weight: RankFusion.lexicalWeight,
      ids: [for (final c in filterOnly) c.id],
    ),
    if (semantic != null)
      RankedList(
        source: 'semantic',
        weight: RankFusion.semanticWeight,
        ids: [for (final h in semantic) h.cardId],
      ),
  ];

  /// The card ids in fused order.
  List<FusedResult> fuse(Map<String, MemoryCard> byId, [List<SemanticHit>? semantic]) =>
      RankFusion.fuse(
        lists(semantic),
        createdAt: (id) =>
            byId[id]?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      ).where((r) => byId.containsKey(r.id)).toList();
}
