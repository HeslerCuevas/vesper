import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../app/motion.dart';
import '../../fx/lantern.dart';
import '../../fx/mist_text.dart';
import '../../fx/mist_veil.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'card_text.dart';
import 'divining_line.dart';
import 'quiet_timestamp.dart';
import 'retry_mark.dart';
import 'waveform_bars.dart';

final _never = ValueNotifier<int>(0);

/// One memory as an archival index card: a serif title, a two or three line excerpt,
/// a warm-stone waveform for voice notes and a quiet timestamp. A hairline border and
/// nothing else. Actions live in the detail drawer, never on the card.
///
/// Decay is visual only (GR-03). A card that has not been touched for days gathers mist
/// in its margins and its text fades, never below 4.5:1 contrast. Hover, keyboard focus,
/// the open card, the touch reading band and a long press restore full clarity within
/// 120 ms (instantly under reduced motion).
class IndexCard extends ConsumerWidget {
  const IndexCard({
    required this.card,
    required this.now,
    required this.onTap,
    this.selected = false,
    this.fillHeight = false,
    super.key,
  });

  final MemoryCard card;

  /// The current time, for the timestamp ("Today", "Yesterday") and for decay.
  final DateTime now;
  final VoidCallback onTap;

  /// The card is open in the detail drawer.
  final bool selected;

  /// Stretch to the row's height and keep the timestamp on the bottom edge, so cards
  /// of one row line up.
  final bool fillHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lantern = LanternScope.maybeOf(context);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    final decayed = Decay.ofCard(card, now: now);

    return ReadingBand(
      builder: (context, inBand) => ListenableBuilder(
        listenable: lantern ?? _never,
        builder: (context, _) {
          final pressLit = lantern?.pressedCardId == card.id;
          return Pressable(
            onTap: onTap,
            onLongPress: lantern == null ? null : () => lantern.pressCard(card.id),
            radius: VesperMetrics.radiusCard,
            semanticLabel: '${cardTitle(card)}. ${quietTimestamp(card.createdAt, now: now)}',
            selected: selected,
            builder: (context, state) {
              final lit = state.hovered || state.focused || selected || inBand || pressLit;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: lit ? 1.0 : decayed),
                duration: reduced ? Duration.zero : VesperMetrics.micro,
                curve: VesperMetrics.microCurve,
                builder: (context, prominence, _) => _CardBody(
                  card: card,
                  now: now,
                  prominence: prominence,
                  raised: state.hovered || selected,
                  fillHeight: fillHeight,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({
    required this.card,
    required this.now,
    required this.prominence,
    required this.raised,
    required this.fillHeight,
  });

  final MemoryCard card;
  final DateTime now;
  final double prominence;
  final bool raised;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final padding = Breakpoint.of(context).isCompact
        ? VesperMetrics.cardPaddingCompact
        : VesperMetrics.cardPaddingWide;
    final excerpt = cardExcerpt(card);
    final voice = isVoiceCard(card);
    final mistedCaption = mistedStyle(type.caption, TextRole.secondary, prominence);
    final marker = cardMarker(card);
    final timestamp = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(quietTimestamp(card.createdAt, now: now), style: mistedCaption),
        if (marker != null) ...[
          const SizedBox(width: VesperMetrics.s3),
          Icon(
            marker,
            size: VesperMetrics.iconSmall,
            color: mistedColor(VesperColors.textSecondary, TextRole.secondary, prominence),
          ),
        ],
        if (isDivining(card)) ...[const SizedBox(width: VesperMetrics.s3), const DiviningLine()],
        if (hasFailedSteps(card)) ...[
          const SizedBox(width: VesperMetrics.s2),
          RetryMark(
            cardId: card.id,
            color: mistedColor(VesperColors.textSecondary, TextRole.secondary, prominence),
          ),
        ],
      ],
    );
    // The hairline fades with the mist, to half its strength at the floor.
    final strength = 1 - 0.5 * Decay.mistIntensity(prominence);

    return AnimatedContainer(
      duration: VesperMetrics.micro,
      curve: VesperMetrics.microCurve,
      decoration: BoxDecoration(
        // One surface step toward `elevated` on hover and while open. Decay only ever
        // meets `surface`: whatever lifts the card also restores its prominence.
        color: raised ? VesperColors.elevated : VesperColors.surface,
        borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
        border: Border.all(color: VesperColors.hairlineAt(strength)),
      ),
      child: MistVeil(
        prominence: prominence,
        seed: card.id,
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                cardTitle(card),
                style: mistedStyle(type.cardTitle, TextRole.primary, prominence),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (excerpt.isNotEmpty) ...[
                const SizedBox(height: VesperMetrics.s3),
                Text(
                  excerpt,
                  style: mistedStyle(type.body, TextRole.secondary, prominence),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (voice) ...[
                const SizedBox(height: VesperMetrics.s4),
                Row(
                  children: [
                    Icon(
                      VesperIcons.voice,
                      size: VesperMetrics.iconSmall,
                      color: mistedColor(
                        VesperColors.textSecondary,
                        TextRole.secondary,
                        prominence,
                      ),
                    ),
                    const SizedBox(width: VesperMetrics.s2),
                    Flexible(child: WaveformBars(heights: waveformHeights(card.id))),
                  ],
                ),
              ],
              if (fillHeight)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: VesperMetrics.s5),
                    child: Align(alignment: Alignment.bottomLeft, child: timestamp),
                  ),
                )
              else ...[
                const SizedBox(height: VesperMetrics.s5),
                timestamp,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
