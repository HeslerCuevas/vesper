import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../fx/ash_stage.dart';
import '../../fx/ember_wash.dart';
import '../../fx/lantern.dart';
import '../../fx/mist_text.dart';
import '../../fx/mist_veil.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_motion.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../compile/selection_controller.dart';
import '../contradictions/contradiction_badge.dart';
import '../search/card_highlight.dart';
import '../search/highlighted_text.dart';
import '../search/play_from_chip.dart';
import '../triage/card_keys.dart';
import '../triage/card_menu.dart';
import '../triage/card_swipe.dart';
import 'card_bodies.dart';
import 'card_view_model.dart';
import 'divining_line.dart';
import 'quiet_timestamp.dart';
import 'retry_mark.dart';
import 'urgency_providers.dart';

final _never = ValueNotifier<int>(0);

/// A safe count of the characters of an excerpt that fit in its two lines on the narrowest card. A match further in is not seen,
/// so the card shows a snippet around it instead.
const _previewChars = 45;

/// One memory as an archival index card: a serif title, a short preview (or a table, a
/// picture, a link header), a warm-stone waveform for voice notes and a quiet timestamp. A
/// hairline border and nothing else. Actions live in the detail drawer, never on a resting
/// card.
///
/// The card watches only its own [CardViewModel], so one changed memory rebuilds one card.
///
/// Decay is visual only (GR-03). A card that has not been touched for days gathers mist
/// in its margins and its text fades, never below 4.5:1 contrast. Hover, keyboard focus,
/// the open card, the touch reading band and a long press restore full clarity within
/// 120 ms (instantly under reduced motion).
class IndexCard extends ConsumerWidget {
  const IndexCard({
    required this.cardId,
    required this.onTap,
    this.selected = false,
    this.fillHeight = false,
    this.highlight,
    this.pulsing = false,
    super.key,
  });

  final String cardId;
  final VoidCallback onTap;

  /// The card is open in the detail drawer.
  final bool selected;

  /// Stretch to the row's height and keep the timestamp on the bottom edge, so cards
  /// of one row line up.
  final bool fillHeight;

  /// Why this card is a search result: the words to underline and, when the match is in a field the
  /// card does not show, the snippet around it. A search hit renders at full clarity, whatever its
  /// decay (the lantern effect, Requirement 7.3).
  final CardHighlight? highlight;

  /// An answer's citation just sent the reader here: the card steps up to the raised surface.
  final bool pulsing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(cardViewModelProvider(cardId));
    if (model == null) return const SizedBox.shrink();
    // The current time, for "Today" / "Yesterday" and for decay.
    final now = ref.watch(nowProvider);
    final lantern = LanternScope.maybeOf(context);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    final decayed = model.prominenceAt(now);
    final urgency = ref.watch(urgencyProvider(cardId));
    // Picked for Compile (spec 04, task 11.1). While anything is picked a tap picks too.
    final picked = ref.watch(isSelectedProvider(cardId));
    final picking = ref.watch(selectionActiveProvider);

    return CardSwipe(
      cardId: cardId,
      child: DissolveTarget(
        cardId: cardId,
        child: CardKeys(
          cardId: cardId,
          onOpen: onTap,
          child: ReadingBand(
            builder: (context, inBand) => ListenableBuilder(
              listenable: lantern ?? _never,
              builder: (context, _) {
                final pressLit = lantern?.pressedCardId == cardId;
                return Pressable(
                  onTap: () {
                    if (picking || SelectionController.modifierHeld) {
                      ref.read(selectionProvider.notifier).toggle(cardId);
                    } else {
                      onTap();
                    }
                  },
                  // A long press lights the card (touch) and picks it for Compile.
                  onLongPress: () {
                    lantern?.pressCard(cardId);
                    ref.read(selectionProvider.notifier).toggle(cardId);
                  },
                  radius: VesperMetrics.radiusCard,
                  // The card holds its own menu, badge, play chip and task controls.
                  holdsControls: true,
                  semanticLabel:
                      '${model.title}. ${quietTimestamp(model.createdAt, now: now)}${picked ? '. Selected' : ''}',
                  selected: selected || picked,
                  builder: (context, state) {
                    final lit =
                        state.hovered ||
                        state.focused ||
                        selected ||
                        inBand ||
                        pressLit ||
                        highlight != null;
                    // The card gives a little under a finger, then lets go.
                    return PressScale(
                      pressed: state.pressed,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: lit ? 1.0 : decayed),
                        duration: reduced ? Duration.zero : VesperMetrics.micro,
                        curve: VesperMetrics.microCurve,
                        builder: (context, prominence, _) => _CardBody(
                          model: model,
                          now: now,
                          prominence: prominence,
                          urgency: urgency,
                          raised: state.hovered || selected || pulsing || picked,
                          picked: picked,
                          picking: picking,
                          showControls: state.hovered || state.focused,
                          fillHeight: fillHeight,
                          highlight: highlight,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({
    required this.model,
    required this.now,
    required this.prominence,
    required this.urgency,
    required this.raised,
    required this.picked,
    required this.picking,
    required this.showControls,
    required this.fillHeight,
    required this.highlight,
  });

  final CardViewModel model;
  final DateTime now;
  final double prominence;

  /// The Cursed Embers state: a quiet terracotta wash inside the card (spec 03, task 5.2).
  final Urgency urgency;
  final bool raised;

  /// Picked for Compile: a small check shows in the corner.
  final bool picked;

  /// Something is picked, so the card's own menu stays out of the way.
  final bool picking;

  /// Hovered or keyboard focused: the card's task controls replace its quiet note.
  final bool showControls;
  final bool fillHeight;
  final CardHighlight? highlight;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final compact = Breakpoint.of(context).isCompact;
    final padding = compact ? VesperMetrics.cardPaddingCompact : VesperMetrics.cardPaddingWide;
    final excerpt = model.excerpt;
    final marker = model.marker;
    final link = model.link;
    final imageId = model.imageMediaId;
    final voice = model.voice;
    final table = model.table;
    final muted = mistedColor(VesperColors.textSecondary, TextRole.secondary, prominence);

    final timestamp = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          quietTimestamp(model.createdAt, now: now),
          style: mistedStyle(type.caption, TextRole.secondary, prominence),
        ),
        if (model.isPinned) ...[
          const SizedBox(width: VesperMetrics.s3),
          const Icon(VesperIcons.pin, size: VesperMetrics.iconSmall, color: VesperColors.accent),
        ],
        if (marker != null) ...[
          const SizedBox(width: VesperMetrics.s3),
          Icon(marker, size: VesperMetrics.iconSmall, color: muted),
        ],
        if (model.divining) ...[const SizedBox(width: VesperMetrics.s3), const DiviningLine()],
        if (model.canRetry && !model.divining) ...[
          const SizedBox(width: VesperMetrics.s2),
          RetryMark(cardId: model.id, color: muted),
        ],
      ],
    );
    // The hairline fades with the mist, to half its strength at the floor.
    final strength = 1 - 0.5 * Decay.mistIntensity(prominence);

    // A table replaces the text preview; everything else keeps the two-line preview.
    final terms = highlight?.terms ?? const <String>[];
    final excerptSpans = Highlighter.spans(excerpt, terms);
    // A match in a field the card does not show (a transcript, OCR text, a link snapshot, or text
    // beyond the preview) is shown as a short snippet in place of the excerpt.
    final farMatch = excerptSpans.isNotEmpty && excerptSpans.first.start > _previewChars;
    final snippet = highlight == null
        ? null
        : farMatch
        ? windowAround(excerpt, excerptSpans)
        : (excerptSpans.isEmpty && highlight!.hasSnippet ? highlight!.snippet : null);
    final showExcerpt = (excerpt.isNotEmpty || snippet != null) && table == null;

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
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          // The embers sit behind the mist and the text, inside the hairline.
          if (urgency.active) Positioned.fill(child: EmberWash(urgency: urgency)),
          MistVeil(
            prominence: prominence,
            seed: model.id,
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // A title Vesper writes after reading the memory arrives as a crossfade.
                  DigestSwitcher(
                    child: KeyedSubtree(
                      key: ValueKey<String>(model.title),
                      child: HighlightedText(
                        model.title,
                        spans: Highlighter.spans(model.title, terms),
                        style: mistedStyle(type.cardTitle, TextRole.primary, prominence),
                        maxLines: 2,
                      ),
                    ),
                  ),
                  if (link != null) ...[
                    const SizedBox(height: VesperMetrics.s2),
                    CardLinkHeader(link: link, headline: model.title, prominence: prominence),
                  ],
                  if (imageId != null) ...[
                    const SizedBox(height: VesperMetrics.s3),
                    CardImageThumbnail(mediaId: imageId, prominence: prominence),
                  ],
                  if (table != null) ...[
                    const SizedBox(height: VesperMetrics.s3),
                    CardTablePreview(preview: table, prominence: prominence),
                  ],
                  if (showExcerpt) ...[
                    const SizedBox(height: VesperMetrics.s3),
                    DigestSwitcher(
                      child: KeyedSubtree(
                        // Keyed by the memory's own words, so a search highlight never fades.
                        key: ValueKey<String>(excerpt),
                        child: HighlightedText(
                          snippet?.text ?? excerpt,
                          spans: snippet?.spans ?? excerptSpans,
                          style: mistedStyle(type.body, TextRole.secondary, prominence),
                          maxLines: 2,
                        ),
                      ),
                    ),
                    if (highlight?.seekSec != null) ...[
                      const SizedBox(height: VesperMetrics.s2),
                      PlayFromChip(cardId: model.id, seconds: highlight!.seekSec!),
                    ],
                  ],
                  if (voice != null) ...[
                    const SizedBox(height: VesperMetrics.s2),
                    MiniEvp(cardId: model.id, voice: voice, prominence: prominence),
                  ],
                  CardActionSlot(
                    cardId: model.id,
                    showControls: showControls,
                    prominence: prominence,
                  ),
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
          // The quiet menu shows on hover and focus only, like the other controls.
          if (showControls && !picking)
            Positioned(
              top: VesperMetrics.s2,
              right: VesperMetrics.s2,
              child: CardMenuButton(cardId: model.id),
            ),
          if (picked)
            const Positioned(
              top: VesperMetrics.s3,
              right: VesperMetrics.s3,
              child: Icon(
                VesperIcons.done,
                size: VesperMetrics.iconSmall,
                color: VesperColors.accent,
              ),
            ),
          // A memory that disagrees with an earlier one carries a small doubled-outline badge in its
          // bottom corner (spec 04, task 7.2). Only the badge is doubled; the card is not touched.
          Positioned(right: 0, bottom: 0, child: ContradictionBadge(cardId: model.id)),
        ],
      ),
    );
  }
}
