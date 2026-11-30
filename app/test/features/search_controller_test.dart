import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/search/semantic_search.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/card_factory.dart';

/// Spec 04 task 2.3: the debounced, progressive hybrid search.
void main() {
  late VesperDatabase db;
  late ProviderContainer container;

  final now = DateTime.now().toUtc();

  setUp(() => db = VesperDatabase(NativeDatabase.memory()));
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Embedding emb(List<double> v) => Embedding(model: 'm', dims: v.length, vector: v);

  MemoryCard card(
    String id, {
    String? text,
    String? headline,
    DateTime? at,
    Vibe? vibe,
    List<double>? vector,
    bool voice = false,
    List<String> palette = const [],
    List<Entity> entities = const [],
  }) {
    final base = makeCard(
      id,
      createdAt: at ?? now.subtract(const Duration(days: 3)),
      text: text,
      headline: headline,
      voice: voice,
    );
    return base.copyWith(
      moodProfile: vibe == null ? null : MoodProfile(primaryVibe: vibe),
      embedding: vector == null ? null : emb(vector),
      visualMetadata: palette.isEmpty ? null : VisualMetadata(hexPalette: palette),
      entities: entities,
    );
  }

  /// Builds the container over a vault holding [cards].
  Future<VesperSearchController> open(List<MemoryCard> cards, {QueryEmbedder? embedder}) async {
    final seeded = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    for (final c in cards) {
      await seeded.read(cardRepositoryProvider).upsert(c);
    }
    seeded.dispose();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        queryEmbedderProvider.overrideWithValue(embedder),
      ],
    );
    container.listen(allCardsProvider, (_, _) {});
    container.listen(searchControllerProvider, (_, _) {});
    await container.read(allCardsProvider.future);
    return container.read(searchControllerProvider.notifier);
  }

  SearchState state() => container.read(searchControllerProvider);

  Future<void> until(
    bool Function(SearchState s) test, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final sw = Stopwatch()..start();
    while (!test(state())) {
      if (sw.elapsed > timeout) fail('condition not met in $timeout; state: ${state().query}');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  List<String> ids() => [for (final r in state().results) r.cardId];

  test('typing waits for the debounce, then shows lexical results', () async {
    final search = await open([
      card('a', text: 'notes about pricing models'),
      card('b', text: 'a grocery list'),
    ]);
    search.setQuery('pricing');
    expect(state().searching, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(state().results, isEmpty, reason: 'still inside the 120 ms debounce');
    await until((s) => s.results.isNotEmpty);
    expect(ids(), ['a']);
    expect(state().searching, isFalse);
    expect(state().semantic, SemanticStatus.notUsed, reason: 'no backend');
    expect(state().results.single.lexical?.field, isNotNull);
  });

  test('empty text clears at once and discards a pending search', () async {
    final search = await open([card('a', text: 'pricing')]);
    search.setQuery('pricing');
    search.setQuery('');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(state().active, isFalse);
    expect(state().results, isEmpty);
  });

  test('a newer query wins over a slower older one', () async {
    final search = await open([
      card('a', text: 'apples and pears'),
      card('b', text: 'bananas and plums'),
    ]);
    search.setQuery('apples');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    search.setQuery('bananas');
    await until((s) => s.results.isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(ids(), ['b']);
  });

  group('semantic merge (Requirement 1.3 and 1.4)', () {
    final vault = [
      card('lex', text: 'pricing models for the app', vector: [1, 0, 0]),
      card('sem', text: 'what should we charge for subscriptions', vector: [0.9, 0.3, 0]),
      card('other', text: 'a grocery list', vector: [0, 0, 1]),
    ];

    test('lexical results appear first, then the semantic ones merge in', () async {
      final gate = Completer<Embedding>();
      final search = await open(vault, embedder: (_) => gate.future);
      search.setQuery('pricing');
      await until((s) => s.results.isNotEmpty);
      expect(ids(), ['lex']);
      expect(state().semantic, SemanticStatus.pending);

      gate.complete(emb([1, 0.1, 0]));
      await until((s) => s.semantic == SemanticStatus.merged);
      expect(ids().first, 'lex', reason: 'in both sources, so it stays first');
      expect(ids(), contains('sem'));
      expect(ids(), isNot(contains('other')));
      expect(state().results.firstWhere((r) => r.cardId == 'sem').similarity, greaterThan(0.5));
      expect(state().results.first.score, closeTo(1.0, 1e-9));
    });

    test('an embedding that never arrives leaves lexical results and no error', () async {
      final never = Completer<Embedding>();
      final search = await open(vault, embedder: (_) => never.future);
      search.setQuery('pricing');
      await until(
        (s) => s.semantic == SemanticStatus.unavailable,
        timeout: const Duration(seconds: 4),
      );
      expect(ids(), ['lex']);
    });

    test('a failing endpoint is silent', () async {
      final search = await open(vault, embedder: (_) async => throw StateError('offline'));
      search.setQuery('pricing');
      await until((s) => s.semantic == SemanticStatus.unavailable);
      expect(ids(), ['lex']);
    });

    test('the semantic search respects hard filters', () async {
      final old = card(
        'old',
        text: 'cost of plans',
        at: DateTime.utc(2025, 1, 1),
        vector: [1, 0, 0],
      );
      final recent = card(
        'recent',
        text: 'cost of plans',
        at: now.subtract(const Duration(days: 1)),
        vector: [1, 0, 0],
      );
      final search = await open([old, recent], embedder: (_) async => emb([1, 0, 0]));
      search.setQuery('subscriptions yesterday');
      await until((s) => s.semantic == SemanticStatus.merged);
      expect(ids(), ['recent']);
    });
  });

  group('interpreted filters', () {
    test('a query becomes hard filters and its chips can be removed', () async {
      final search = await open([
        card(
          'v',
          text: 'lunch with Carlos',
          voice: true,
          entities: const [Entity(type: EntityType.person, name: 'Carlos')],
        ),
        card(
          't',
          text: 'lunch with Carlos again',
          entities: const [Entity(type: EntityType.person, name: 'Carlos')],
        ),
      ]);
      search.setQuery('voice notes mentioning Carlos');
      await until((s) => s.results.isNotEmpty);
      expect(ids(), ['v']);
      expect(state().plan.filters.map((f) => f.label), ['Voice notes', 'Carlos']);

      search.removeFilter('modality:audio');
      await until((s) => s.results.length == 2);
      expect(ids().toSet(), {'v', 't'});
      expect(state().dismissed, {'modality:audio'});
      expect(state().plan.filters.map((f) => f.label), ['Carlos']);
    });

    test('a removed chip comes back only if the query still says it', () async {
      final search = await open([
        card('a', text: 'pricing yesterday', at: now.subtract(const Duration(hours: 20))),
      ]);
      search.setQuery('pricing yesterday');
      await until((s) => s.plan.timeRange != null);
      search.removeFilter(state().plan.filters.single.key);
      await until((s) => s.plan.timeRange == null);

      search.setQuery('pricing last week');
      await until((s) => s.plan.timeLabel == 'Last week');
      expect(state().dismissed, isEmpty);
    });

    test('a query that is only a filter lists every match, newest first', () async {
      final search = await open([
        card('old', text: 'x', voice: true, at: now.subtract(const Duration(days: 5))),
        card('new', text: 'y', voice: true, at: now.subtract(const Duration(days: 1))),
        card('text', text: 'z'),
      ]);
      search.setQuery('voice notes');
      await until((s) => s.results.isNotEmpty);
      expect(ids(), ['new', 'old']);
    });
  });

  group('vibe and color chips', () {
    test('a vibe chip filters by mood and counts come from the vault', () async {
      final search = await open([
        card('a', text: 'one', vibe: Vibe.inspired),
        card('b', text: 'two', vibe: Vibe.inspired),
        card('c', text: 'three', vibe: Vibe.calm),
        card('d', text: 'four'),
      ]);
      final counts = container.read(vibeCountsProvider);
      expect(counts, {Vibe.inspired: 2, Vibe.calm: 1});

      search.toggleVibe(Vibe.calm);
      await until((s) => s.results.isNotEmpty);
      expect(ids(), ['c']);
      expect(state().active, isTrue);

      search.toggleVibe(Vibe.calm);
      await until((s) => !s.active);
      expect(state().results, isEmpty);
    });

    test('a swatch ranks matching palettes and combines with text', () async {
      final search = await open([
        card('purple', text: 'site', palette: ['#4B0082']),
        card('green', text: 'site', palette: ['#006400']),
      ]);
      expect(colorSwatchNames, hasLength(12));
      search.toggleSwatch('purple');
      await until((s) => s.results.isNotEmpty);
      expect(ids(), ['purple']);
    });

    test('clear drops the query and every chip', () async {
      final search = await open([card('a', text: 'one', vibe: Vibe.calm)]);
      search.setQuery('one');
      search.toggleVibe(Vibe.calm);
      await until((s) => s.results.isNotEmpty);
      search.clear();
      expect(state().active, isFalse);
      expect(state().vibes, isEmpty);
      expect(state().results, isEmpty);
    });
  });
}
