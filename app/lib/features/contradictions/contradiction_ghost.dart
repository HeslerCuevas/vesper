import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../fx/ghost_card.dart';
import '../inspection/inspection_actions.dart';
import '../stream/card_text.dart';
import '../stream/quiet_timestamp.dart';
import '../stream/stream_providers.dart';
import 'contradiction_providers.dart';

/// [span] as it is written in [card], with a few words of the text around it. The quote is cut
/// at word boundaries and marked with an ellipsis where text was left out. When the span is no
/// longer in the card (it was edited since), the span stands alone.
GhostQuote quoteIn(MemoryCard card, String span, {int radius = 64}) {
  for (final field in ContradictionValidator.fieldsOf(card)) {
    final at = field.indexOf(span);
    if (at < 0) continue;
    final end = at + span.length;

    var from = math.max(0, at - radius);
    if (from > 0) {
      final space = field.indexOf(RegExp(r'\s'), from);
      if (space != -1 && space < at) from = space + 1;
    }
    var to = math.min(field.length, end + radius);
    if (to < field.length) {
      final space = field.lastIndexOf(RegExp(r'\s'), to);
      if (space > end) to = space;
    }
    String tidy(String s) => s.replaceAll(RegExp(r'\s+'), ' ');
    return GhostQuote(
      before: '${from > 0 ? '\u2026' : ''}${tidy(field.substring(from, at))}',
      span: tidy(span),
      after: '${tidy(field.substring(end, to))}${to < field.length ? '\u2026' : ''}',
    );
  }
  return GhostQuote(span: span.replaceAll(RegExp(r'\s+'), ' '));
}

/// One contradiction as a [GhostCard]: the earlier memory, both quoted spans and, while the
/// contradiction is open, the two ways to settle it. Used floating over the stream by the badge
/// and set in the Contradiction alerts section of the inspection view.
class ContradictionGhost extends ConsumerWidget {
  const ContradictionGhost({
    required this.contradiction,
    this.viewedFrom,
    this.floating = true,
    this.onSettled,
    this.driftFrom = const Offset(12, 0),
    super.key,
  });

  final Contradiction contradiction;

  /// The memory being looked at. The ghost shows the one on the other side of the contradiction:
  /// the earlier memory from the newer one, and the newer memory from the earlier one. Defaults to
  /// the newer memory, which is where the badge is.
  final String? viewedFrom;
  final bool floating;
  final Offset driftFrom;

  /// Called after Dismiss or Resolved, so a floating ghost can close itself.
  final VoidCallback? onSettled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final older = ref.watch(cardProvider(contradiction.olderCardId)).value;
    final newer = ref.watch(cardProvider(contradiction.newerCardId)).value;
    if (older == null || newer == null) return const SizedBox.shrink();
    final other = viewedFrom == older.id ? newer : older;
    final now = ref.watch(nowProvider);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    final actions = ref.read(contradictionActionsProvider);

    return GhostCard(
      otherTitle: cardTitle(other),
      otherWhen: quietTimestamp(other.createdAt, now: now),
      semanticLabel: viewedFrom == older.id
          ? 'A newer memory that disagrees: ${cardTitle(newer)}'
          : 'An earlier memory that disagrees: ${cardTitle(older)}',
      nowQuote: quoteIn(newer, contradiction.newSpan),
      thenQuote: quoteIn(older, contradiction.oldSpan),
      explanation: contradiction.explanation,
      floating: floating,
      reducedMotion: reduced,
      driftFrom: driftFrom,
      onOpenOther: () {
        onSettled?.call();
        ref.read(inspectionActionsProvider).open(context, other.id);
      },
      onDismiss: contradiction.isActive
          ? () async {
              await actions.dismiss(contradiction.threadId);
              onSettled?.call();
            }
          : null,
      onResolve: contradiction.isActive
          ? () async {
              await actions.resolve(contradiction.threadId);
              onSettled?.call();
            }
          : null,
    );
  }
}
