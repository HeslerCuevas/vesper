import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../fx/astral_threads_overlay.dart';
import '../../fx/planchette_overlay.dart';
import 'answer_controller.dart';
import 'search_controller.dart';

/// Pairs of cards the answer cites together in one bullet (spec 04, task 5). Empty until an answer
/// is shown. Drawn in terracotta.
final coCitedThreadsProvider = Provider<List<AstralThread>>((ref) {
  final answer = ref.watch(answerControllerProvider);
  if (answer.status != AnswerStatus.ready) return const [];
  return [
    for (final (a, b) in Citations.coCitedPairs(answer.bullets, answer.cardIdOf))
      AstralThread(a, b, cited: true),
  ];
});

/// The threads to draw between the current results: every Memory Thread whose two cards are
/// both results, and every pair the answer cites together (Requirement 7.2).
final searchThreadsProvider = FutureProvider.autoDispose<List<AstralThread>>((ref) async {
  final ids = ref.watch(
    searchControllerProvider.select((s) => [for (final r in s.results) r.cardId].join('|')),
  );
  final cited = ref.watch(coCitedThreadsProvider);
  final shown = ids.isEmpty ? const <String>[] : ids.split('|');
  if (shown.length < 2) return cited;

  final db = ref.watch(databaseProvider);
  final rows = await (db.select(
    db.threads,
  )..where((t) => t.aId.isIn(shown) & t.bId.isIn(shown))).get();
  final citedKeys = {for (final c in cited) _pair(c.a, c.b)};
  return [
    ...cited,
    for (final row in rows)
      if (!citedKeys.contains(_pair(row.aId, row.bId))) AstralThread(row.aId, row.bId),
  ];
});

String _pair(String a, String b) => a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

/// The Astral Threads layer of the search results. Sits under the cards.
class SearchThreadsLayer extends ConsumerWidget {
  const SearchThreadsLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(searchThreadsProvider).value ?? const <AstralThread>[];
    return AstralThreadsOverlay(threads: threads);
  }
}

/// The Planchette layer of the search results. Sits over the cards.
class SearchPlanchetteLayer extends ConsumerWidget {
  const SearchPlanchetteLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref.watch(
      searchControllerProvider.select((s) => s.results.take(3).map((r) => r.cardId).join('|')),
    );
    final query = ref.watch(searchControllerProvider.select((s) => s.plan.original));
    return PlanchetteOverlay(
      targets: top.isEmpty ? const [] : top.split('|'),
      generation: query.hashCode,
    );
  }
}
