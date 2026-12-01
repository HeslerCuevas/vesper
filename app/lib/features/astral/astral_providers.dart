import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/map/layout_runner.dart';
import '../dossiers/dossier_providers.dart';
import '../stream/card_view_model.dart';
import 'astral_scene.dart';

/// Where the layout runs. Tests replace it with an in-process runner.
final layoutRunnerProvider = Provider<LayoutRunner>((ref) => const PlatformLayoutRunner());

/// Every Memory Thread as a pair of cards, re-read whenever a thread is written.
final astralEdgesProvider = StreamProvider<List<AstralEdge>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.threads)
      .watch()
      .map(
        (rows) => [
          for (final r in rows) AstralEdge(r.aId, r.bId, contradiction: r.type == 'contradiction'),
        ],
      );
});

/// A short fingerprint of what shapes the map: which memories exist, whether and how each is
/// embedded, its tags, and the threads between them. It changes when the map would, and not when a
/// memory is merely opened or pinned, so the layout is not redone for those.
String vaultVersion(
  List<MemoryCard> cards,
  List<AstralEdge> edges, {
  Map<String, Float32List> vectors = const {},
}) {
  var h = 0x811c9dc5;
  void mix(String text) {
    for (final unit in text.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0x7fffffff;
    }
    h = ((h ^ 0x1f) * 0x01000193) & 0x7fffffff;
  }

  final sortedCards = [...cards]..sort((a, b) => a.id.compareTo(b.id));
  for (final c in sortedCards) {
    mix(c.id);
    mix('${vectors[c.id]?.length ?? 0}');
    mix(c.topicTags.join(','));
  }
  final keys = [
    for (final e in edges)
      '${e.a.compareTo(e.b) <= 0 ? e.a : e.b}|${e.a.compareTo(e.b) <= 0 ? e.b : e.a}',
  ]..sort();
  for (final k in keys) {
    mix(k);
  }
  return '${cards.length}-${edges.length}-${h.toRadixString(16)}';
}

/// The layout input for [cards]: embeddings as flat vectors, tags, and threads.
AstralLayoutInput layoutInputFor(
  List<MemoryCard> cards,
  List<AstralEdge> edges,
  String version,
  Map<String, Float32List> vectors,
) => AstralLayoutInput(
  version: version,
  nodes: [
    for (final c in cards) AstralNodeInput(id: c.id, vector: vectors[c.id], tags: c.topicTags),
  ],
  edges: [for (final e in edges) (e.a, e.b)],
);

/// The stored embedding of every card, by card id. A card read from the database does not carry
/// its embedding (it lives in its own table), so the map reads the table itself.
final astralVectorsProvider = StreamProvider<Map<String, Float32List>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.embeddings).watch().map((rows) => {for (final r in rows) r.cardId: r.vector});
});

/// Layouts already computed, by vault version (the cache of task 9.1). Lives as long as the app.
final layoutCacheProvider = Provider<Map<String, AstralLayoutResult>>((ref) => {});

/// The laid-out map for the current vault, computed off the UI thread and remembered by vault
/// version. While a new layout is being computed the previous one stays on screen.
final astralLayoutProvider = FutureProvider<AstralLayoutResult?>((ref) async {
  final cards = ref.watch(allCardsProvider).value;
  final edges = ref.watch(astralEdgesProvider).value;
  final vectors = ref.watch(astralVectorsProvider).value;
  if (cards == null || edges == null || vectors == null) return null;
  final version = vaultVersion(cards, edges, vectors: vectors);
  final cache = ref.read(layoutCacheProvider);
  final known = cache[version];
  if (known != null) return known;
  final result = await ref
      .read(layoutRunnerProvider)
      .run(layoutInputFor(cards, edges, version, vectors));
  cache[version] = result;
  // A handful is enough: the user moves between a few versions at most.
  while (cache.length > 4) {
    cache.remove(cache.keys.first);
  }
  return result;
});

/// The scene the painter draws: the layout joined with the cards, threads and dossiers.
final astralSceneProvider = Provider<AstralScene?>((ref) {
  final layout = ref.watch(astralLayoutProvider).value;
  if (layout == null) return null;
  final edges = ref.watch(astralEdgesProvider).value ?? const <AstralEdge>[];
  final index = ref.watch(cardIndexProvider);
  final people = [
    for (final e in ref.watch(dossierEntriesProvider))
      AstralPerson(
        id: e.dossier.id,
        name: e.dossier.name,
        cardIds: [for (final c in e.mentions) c.id],
      ),
  ];
  return AstralScene.build(
    layout: layout,
    cards: index,
    threads: edges,
    people: people,
    now: clock.now(),
  );
});

/// Whether the inspection view is open beside the map (desktop). A tap on a star shows a
/// preview first; the pane opens one more tap later (Requirement 11.4).
class AstralInspectingNotifier extends Notifier<bool> {
  @override
  bool build() {
    // Closing the memory (Esc) or choosing none closes the pane with it.
    ref.listen(selectedCardIdProvider, (_, id) {
      if (id == null && state) state = false;
    });
    return false;
  }

  void open() => state = true;

  void close() => state = false;
}

final astralInspectingProvider = NotifierProvider<AstralInspectingNotifier, bool>(
  AstralInspectingNotifier.new,
);
