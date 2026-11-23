import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'card_text.dart';
import 'quiet_timestamp.dart';
import 'waveform_bars.dart';

/// One memory as an archival index card: a serif title, a two or three line excerpt,
/// a warm-stone waveform for voice notes and a quiet timestamp. A hairline border and
/// nothing else. Actions live in the detail drawer, never on the card.
class IndexCard extends StatelessWidget {
  const IndexCard({
    required this.card,
    required this.now,
    required this.onTap,
    this.selected = false,
    this.fillHeight = false,
    super.key,
  });

  final MemoryCard card;

  /// The current time, for the timestamp ("Today", "Yesterday").
  final DateTime now;
  final VoidCallback onTap;

  /// The card is open in the detail drawer.
  final bool selected;

  /// Stretch to the row's height and keep the timestamp on the bottom edge, so cards
  /// of one row line up.
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final padding = Breakpoint.of(context).isCompact
        ? VesperMetrics.cardPaddingCompact
        : VesperMetrics.cardPaddingWide;
    final excerpt = cardExcerpt(card);
    final voice = isVoiceCard(card);
    final timestamp = Text(quietTimestamp(card.createdAt, now: now), style: type.caption);

    return Pressable(
      onTap: onTap,
      radius: VesperMetrics.radiusCard,
      semanticLabel: '${cardTitle(card)}. ${quietTimestamp(card.createdAt, now: now)}',
      selected: selected,
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        curve: VesperMetrics.microCurve,
        decoration: BoxDecoration(
          // One surface step toward `elevated` on hover and while open.
          color: state.hovered || selected ? VesperColors.elevated : VesperColors.surface,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          border: Border.all(color: VesperColors.hairline),
        ),
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              cardTitle(card),
              style: type.cardTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (excerpt.isNotEmpty) ...[
              const SizedBox(height: VesperMetrics.s3),
              Text(excerpt, style: type.body, maxLines: 3, overflow: TextOverflow.ellipsis),
            ],
            if (voice) ...[
              const SizedBox(height: VesperMetrics.s4),
              Row(
                children: [
                  const Icon(
                    VesperIcons.voice,
                    size: VesperMetrics.iconSmall,
                    color: VesperColors.textSecondary,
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
    );
  }
}
