import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/digest_providers.dart';
import '../../app/providers.dart';
import '../../data/search/embedding_index.dart';
import '../../data/search/embedding_matrix.dart';
import '../../data/search/lexical_search.dart';
import '../../data/search/semantic_search.dart';
import '../stream/card_view_model.dart';
import 'instant_search.dart';

// ---------------------------------------------------------------- services

final embeddingIndexProvider = Provider<EmbeddingIndex>((ref) {
  final index = EmbeddingIndex(ref.watch(databaseProvider));
  ref.onDispose(index.dispose);
  return index;
});

final lexicalSearchProvider = Provider<LexicalSearch>(
  (ref) => LexicalSearch(ref.watch(databaseProvider)),
);

/// The backend's embedder, or null when the build has none. Tests override it.
final queryEmbedderProvider = Provider<QueryEmbedder?>(
  (ref) => ref.watch(digestApiProvider)?.embed,
);

final semanticSearchProvider = Provider<SemanticSearch>(
  (ref) => SemanticSearch(
    index: ref.watch(embeddingIndexProvider),
    embedder: ref.watch(queryEmbedderProvider),
  ),
);

/// The people and places the vault knows, for reading names in a query.
final queryVocabularyProvider = Provider<QueryVocabulary>(
  (ref) => QueryVocabulary.fromCards(ref.watch(allCardsProvider).value ?? const <MemoryCard>[]),
);

// ------------------------------------------------------------------- state

/// Where the semantic part of a search stands.
enum SemanticStatus {
  /// Nothing to embed (no free text) or no backend: lexical and structured only.
  notUsed,

  /// The query embedding is on its way; lexical results are already on screen.
  pending,

  /// Semantic results were merged in.
  merged,

  /// The embedding was slow or unreachable. Results stand as they are, silently.
  unavailable,
}

/// One result: a card, its fused score and why it matched.
@immutable
class SearchResult {
  const SearchResult({
    required this.cardId,
    required this.score,
    this.lexical,
    this.similarity,
    this.structuredScore,
  });

  final String cardId;

  /// Fused score in [0, 1].
  final double score;
  final LexicalHit? lexical;

  /// Cosine similarity to the query, when the semantic search returned this card.
  final double? similarity;
  final double? structuredScore;
}

@immutable
class SearchState {
  const SearchState({
    this.query = '',
    this.plan = QueryPlan.empty,
    this.results = const [],
    this.searching = false,
    this.semantic = SemanticStatus.notUsed,
    this.vibes = const {},
    this.swatches = const {},
    this.dismissed = const {},
    this.firstResultsAfter,
  });

  /// What is in the search field.
  final String query;

  /// The query as understood, with removed filters left out and picked vibes and colors in.
  final QueryPlan plan;
  final List<SearchResult> results;

  /// A search is running and nothing has come back yet.
  final bool searching;
  final SemanticStatus semantic;

  /// Vibe chips and color swatches the user picked.
  final Set<Vibe> vibes;
  final Set<String> swatches;

  /// Interpreted filters the user removed with their chip.
  final Set<String> dismissed;

  /// How long the first (lexical and structured) results took, for the latency benchmark.
  final Duration? firstResultsAfter;

  /// Vibes and colors the user picked (the Filters toggle counts them).
  int get pickedFilterCount => vibes.length + swatches.length;

  bool get hasPickedFilter => pickedFilterCount > 0;

  /// Whether search is in use: the stream gives way to results.
  bool get active => query.trim().isNotEmpty || vibes.isNotEmpty || swatches.isNotEmpty;

  SearchState copyWith({
    String? query,
    QueryPlan? plan,
    List<SearchResult>? results,
    bool? searching,
    SemanticStatus? semantic,
    Set<Vibe>? vibes,
    Set<String>? swatches,
    Set<String>? dismissed,
    Duration? firstResultsAfter,
  }) => SearchState(
    query: query ?? this.query,
    plan: plan ?? this.plan,
    results: results ?? this.results,
    searching: searching ?? this.searching,
    semantic: semantic ?? this.semantic,
    vibes: vibes ?? this.vibes,
    swatches: swatches ?? this.swatches,
    dismissed: dismissed ?? this.dismissed,
    firstResultsAfter: firstResultsAfter ?? this.firstResultsAfter,
  );
}

/// The twelve one-click color swatches (Requirement 4.3), as lexicon names.
const colorSwatchNames = <String>[
  'red',
  'orange',
  'yellow',
  'green',
  'teal',
  'blue',
  'purple',
  'pink',
  'brown',
  'gray',
  'black',
  'white',
];

/// Whether the user opened the Filters toggle. The vibe and color rows also show on their own
/// while one of their filters is picked, so an active filter is never hidden.
class FiltersOpenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void close() => state = false;
}

final filtersOpenProvider = NotifierProvider<FiltersOpenNotifier, bool>(FiltersOpenNotifier.new);

// -------------------------------------------------------------- controller

/// Hybrid search (spec 04, task 2.3): a debounced query is read by the [QueryParser], answered
/// at once by full-text and structured search, then merged with semantic results when the
/// query embedding returns (Requirement 1.3).
class VesperSearchController extends Notifier<SearchState> {
  /// Wait after the last keystroke before searching.
  static const debounce = Duration(milliseconds: 120);

  /// Results kept after fusion.
  static const maxResults = 60;

  Timer? _timer;
  int _generation = 0;

  @override
  SearchState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _generation++;
    });
    return const SearchState();
  }

  /// The field changed. Empty text clears at once; anything else waits [debounce].
  void setQuery(String text) {
    state = state.copyWith(query: text, searching: text.trim().isNotEmpty);
    _schedule();
  }

  /// Shows exactly the memories [ids] as the results, with [label] in the field (the Memory
  /// Echo's "Review"). Typing in the field searches again and replaces them.
  void showCards(List<String> ids, {required String label}) {
    _timer?.cancel();
    _generation++;
    state = SearchState(
      query: label,
      results: [for (final id in ids) SearchResult(cardId: id, score: 1)],
    );
  }

  /// Clears the field and every picked chip.
  void clear() {
    _timer?.cancel();
    _generation++;
    state = const SearchState();
  }

  void toggleVibe(Vibe vibe) {
    final next = {...state.vibes};
    if (!next.remove(vibe)) next.add(vibe);
    state = state.copyWith(vibes: next, searching: true);
    _schedule(immediate: true);
  }

  void toggleSwatch(String name) {
    final next = {...state.swatches};
    if (!next.remove(name)) next.add(name);
    state = state.copyWith(swatches: next, searching: true);
    _schedule(immediate: true);
  }

  /// Removes one interpreted filter (a chip of the plan).
  void removeFilter(String key) {
    state = state.copyWith(dismissed: {...state.dismissed, key}, searching: true);
    _schedule(immediate: true);
  }

  /// Runs the search now. Tests and the benchmark use this instead of waiting for the debounce.
  Future<void> flush() {
    _timer?.cancel();
    return _run(++_generation);
  }

  void _schedule({bool immediate = false}) {
    _timer?.cancel();
    final generation = ++_generation;
    if (!state.active) {
      state = const SearchState();
      return;
    }
    if (immediate) {
      unawaited(_run(generation));
    } else {
      _timer = Timer(debounce, () => unawaited(_run(generation)));
    }
  }

  bool _stale(int generation) => generation != _generation || !ref.mounted;

  Future<void> _run(int generation) async {
    final timer = Stopwatch()..start();
    final query = state.query;
    final cards = ref.read(allCardsProvider).value ?? const <MemoryCard>[];
    final byId = {for (final c in cards) c.id: c};
    final now = clock.now();

    final parsed = QueryParser(vocabulary: ref.read(queryVocabularyProvider))
        .parse(query, now: now, utcOffset: now.timeZoneOffset);
    // A removed chip stays removed only while the query still says it.
    final present = {for (final f in parsed.filters) f.key};
    final dismissed = {
      for (final k in state.dismissed)
        if (present.contains(k)) k,
    };
    var plan = parsed.withoutAll(dismissed);
    plan = plan.withExtras(
      moods: state.vibes,
      colors: [
        for (final name in colorSwatchNames)
          if (state.swatches.contains(name)) ?ColorQuery.target(name),
      ],
    );
    if (plan.isEmpty) {
      if (!_stale(generation)) {
        state = state.copyWith(
          plan: plan,
          results: const [],
          searching: false,
          dismissed: dismissed,
        );
      }
      return;
    }

    // Full-text (SQL), structured (Dart) and filter-only results come back together.
    final instant = await InstantSearch.run(
      lexicalSearch: ref.read(lexicalSearchProvider),
      plan: plan,
      cards: cards,
    );
    if (_stale(generation)) return;
    final structuredScores = {for (final s in instant.structured) s.card.id: s.score};

    List<SearchResult> fuse(List<SemanticHit>? semantic) {
      final similarity = {
        for (final h in semantic ?? const <SemanticHit>[]) h.cardId: h.similarity,
      };
      return [
        for (final r in instant.fuse(byId, semantic).take(maxResults))
          SearchResult(
            cardId: r.id,
            score: r.score,
            lexical: instant.lexical[r.id],
            similarity: similarity[r.id],
            structuredScore: structuredScores[r.id],
          ),
      ];
    }

    final semanticSearch = ref.read(semanticSearchProvider);
    final wantsSemantic = plan.hasText && semanticSearch.available;
    state = state.copyWith(
      plan: plan,
      dismissed: dismissed,
      results: fuse(null),
      searching: false,
      semantic: wantsSemantic ? SemanticStatus.pending : SemanticStatus.notUsed,
      firstResultsAfter: timer.elapsed,
    );
    if (!wantsSemantic) return;

    final hits = await semanticSearch.search(
      plan.text,
      accept: (id) {
        final card = byId[id];
        return card != null && HardFilters.accepts(card, plan);
      },
    );
    if (_stale(generation)) return;
    state = hits == null
        ? state.copyWith(semantic: SemanticStatus.unavailable)
        : state.copyWith(results: fuse(hits), semantic: SemanticStatus.merged);
  }
}

final searchControllerProvider = NotifierProvider<VesperSearchController, SearchState>(
  VesperSearchController.new,
);

/// How many cards carry each vibe as their primary mood, for the vibe chips (Requirement 3.2).
final vibeCountsProvider = Provider<Map<Vibe, int>>((ref) {
  final cards = ref.watch(allCardsProvider).value ?? const <MemoryCard>[];
  final counts = <Vibe, int>{};
  for (final c in cards) {
    final v = c.moodProfile?.primaryVibe;
    if (v != null) counts[v] = (counts[v] ?? 0) + 1;
  }
  return counts;
});

/// The card for [id] from the shared card index, for result rendering.
final searchResultCardProvider = Provider.family<MemoryCard?, String>(
  (ref, id) => ref.watch(cardByIdProvider(id)),
);
