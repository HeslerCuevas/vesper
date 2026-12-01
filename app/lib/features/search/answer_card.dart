import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../stream/card_text.dart';
import '../stream/card_view_model.dart' show cardByIdProvider;
import 'answer_controller.dart';
import 'search_pulse.dart';

/// "From your vault": a short cited answer above the results (spec 04, task 5.3).
///
/// Two to six bullets, each ending in clickable `[n]` badges that scroll to the cited card and
/// pulse it. The answer is single-shot: there is no input here and no follow-up. When the answer
/// is unavailable the card is not shown at all.
class AnswerCardSection extends ConsumerWidget {
  const AnswerCardSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(answerControllerProvider);
    if (!answer.visible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s5),
      child: AnswerCard(answer: answer),
    );
  }
}

class AnswerCard extends ConsumerWidget {
  const AnswerCard({required this.answer, super.key});

  final AnswerState answer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final compact = MediaQuery.sizeOf(context).width < 600;
    final padding = compact ? VesperMetrics.cardPaddingCompact : VesperMetrics.cardPaddingWide;
    return Semantics(
      container: true,
      label: 'Answer from your vault',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VesperColors.surface,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('From your vault', style: type.cardTitle),
              const SizedBox(height: VesperMetrics.s3),
              if (answer.status == AnswerStatus.loading)
                Text('Reading your memories.', style: type.body)
              else
                for (final (i, bullet) in answer.bullets.indexed) ...[
                  if (i > 0) const SizedBox(height: VesperMetrics.s3),
                  _BulletLine(bullet: bullet, answer: answer),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BulletLine extends ConsumerWidget {
  const _BulletLine({required this.bullet, required this.answer});

  final AnswerBullet bullet;
  final AnswerState answer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    return Text.rich(
      TextSpan(
        style: type.bodyLarge.copyWith(fontSize: 15),
        children: [
          TextSpan(text: bullet.text),
          for (final ref in bullet.refs) ...[
            const TextSpan(text: ' '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: CitationBadge(number: ref, cardId: answer.cardIdOf(ref)),
            ),
          ],
        ],
      ),
    );
  }
}

/// A `[n]` badge. Tapping it scrolls to the card it cites and pulses it.
class CitationBadge extends ConsumerWidget {
  const CitationBadge({required this.number, required this.cardId, super.key});

  final int number;
  final String? cardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final id = cardId;
    final title = id == null ? null : ref.watch(cardByIdProvider(id)).let(cardTitle);
    return Pressable(
      onTap: id == null ? null : () => unawaited(scrollToResultCard(context, ref, id)),
      semanticLabel: title == null ? 'Source $number' : 'Source $number: $title',
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Text(
          '[$number]',
          style: type.caption.copyWith(
            color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
            decoration: state.hovered ? TextDecoration.underline : TextDecoration.none,
            decorationColor: VesperColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

extension on MemoryCard? {
  /// [f] of this card, or null when there is none.
  String? let(String Function(MemoryCard card) f) {
    final card = this;
    return card == null ? null : f(card);
  }
}
