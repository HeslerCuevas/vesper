import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/providers.dart';
import '../../fx/result_rect_registry.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../inspection/inspection_actions.dart';
import '../stream/card_view_model.dart';
import '../stream/index_card.dart';
import 'card_highlight.dart';
import 'search_controller.dart';
import 'search_pulse.dart';

/// One search result: an Index Card that knows why it matched.
class SearchResultCard extends ConsumerWidget {
  const SearchResultCard({
    required this.result,
    required this.selected,
    required this.fillHeight,
    super.key,
  });

  final SearchResult result;
  final bool selected;
  final bool fillHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(cardByIdProvider(result.cardId));
    if (card == null) return const SizedBox.shrink();
    final plan = ref.watch(searchControllerProvider.select((s) => s.plan));
    final pulsing = ref.watch(
      searchPulseProvider.select((p) => p != null && p.lit && p.cardId == result.cardId),
    );
    // The slot tells the Planchette and the Astral Threads where this card is.
    return ResultSlot(
      cardId: result.cardId,
      child: IndexCard(
        key: ValueKey('result_${result.cardId}'),
        cardId: result.cardId,
        selected: selected,
        fillHeight: fillHeight,
        highlight: CardHighlight.of(result, plan, card),
        pulsing: pulsing,
        onTap: () => ref.read(inspectionActionsProvider).open(context, result.cardId),
      ),
    );
  }
}

/// The quiet line above the results: how many memories, or that nothing matched.
class SearchSummaryLine extends ConsumerWidget {
  const SearchSummaryLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchControllerProvider);
    final type = VesperTypography.of(context);
    final n = state.results.length;
    final String line;
    if (n > 0) {
      line = n == 1 ? '1 memory' : '$n memories';
    } else if (state.searching) {
      line = '';
    } else {
      line = 'Nothing matches that yet. Try fewer words, or remove a filter.';
    }
    if (line.isEmpty) return const SizedBox(height: VesperMetrics.s5);
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s4),
      child: Text(line, style: n > 0 ? type.caption : type.body),
    );
  }
}

/// The results as rows of cards, built lazily like the stream (cards of one row share a
/// height).
class SearchResultsSliver extends ConsumerWidget {
  const SearchResultsSliver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchControllerProvider.select((s) => s.results));
    final selectedId = ref.watch(selectedCardIdProvider);
    final bp = Breakpoint.of(context);
    final gap = bp.isCompact ? VesperMetrics.cardGapCompact : VesperMetrics.cardGapWide;
    final columns = bp.columns;
    final rows = [
      for (var i = 0; i < results.length; i += columns)
        results.sublist(i, (i + columns).clamp(0, results.length)),
    ];
    return SliverList.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        Widget cardFor(SearchResult r) => SearchResultCard(
          result: r,
          selected: bp.hasSidebar && r.cardId == selectedId,
          fillHeight: columns > 1,
        );
        if (columns == 1) {
          return Padding(
            padding: EdgeInsets.only(bottom: gap),
            child: cardFor(row.single),
          );
        }
        return Padding(
          padding: EdgeInsets.only(bottom: gap),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(child: c < row.length ? cardFor(row[c]) : const SizedBox.shrink()),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
