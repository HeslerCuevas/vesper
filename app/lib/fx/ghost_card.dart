import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/pressable.dart';
import '../theme/quiet_button.dart';
import '../theme/vesper_colors.dart';
import '../theme/vesper_metrics.dart';
import '../theme/vesper_typography.dart';

/// A quoted span with a little of the text around it, for a [GhostCard]. The [span] is shown
/// with the soft terracotta underline of a search match.
class GhostQuote {
  const GhostQuote({this.before = '', required this.span, this.after = ''});

  final String before;
  final String span;
  final String after;
}

/// The Phantom Double-Exposure reveal (spec 04, task 7.2, Requirement 10.3): the earlier memory
/// of a contradiction, drifting in beside the newer one as a translucent ghost with both quoted
/// spans side by side, and the two ways to settle it.
///
/// The ghost body (its surface and hairline) is 55% opaque with a slight blur of what lies behind
/// it, which is what makes it a ghost. The words stay fully opaque: text must keep its 4.5:1
/// contrast whatever the card is made of (GR-05), so only the surface is see-through.
class GhostCard extends StatelessWidget {
  const GhostCard({
    required this.otherTitle,
    required this.otherWhen,
    required this.nowQuote,
    required this.thenQuote,
    this.explanation = '',
    this.semanticLabel,
    this.onDismiss,
    this.onResolve,
    this.onOpenOther,
    this.reducedMotion = false,
    this.driftFrom = const Offset(12, 0),
    this.floating = true,
    super.key,
  });

  /// How see-through the ghost's surface is.
  static const double surfaceOpacity = 0.55;

  /// The radius of the slight blur behind the ghost, in logical pixels.
  static const double blurSigma = 3;

  /// How long the ghost takes to drift in.
  static const Duration driftDuration = Duration(milliseconds: 240);

  /// The title and the quiet date of the memory on the other side of the contradiction: the
  /// earlier one when the ghost is shown on the newer memory.
  final String otherTitle;
  final String otherWhen;

  /// The span in the newer memory, and the one in the earlier memory it disagrees with.
  final GhostQuote nowQuote;
  final GhostQuote thenQuote;

  /// The Oracle's one-line reading of the conflict. Empty to leave it out.
  final String explanation;

  /// What assistive technology hears for the card. Defaults to naming the other memory.
  final String? semanticLabel;

  /// Hides the flag. Null for a contradiction already settled: the actions are left out.
  final VoidCallback? onDismiss;

  /// Records "Resolved, I changed my mind".
  final VoidCallback? onResolve;
  final VoidCallback? onOpenOther;

  /// No drift: the ghost is simply there.
  final bool reducedMotion;

  /// Where the ghost starts its drift, relative to where it settles.
  final Offset driftFrom;

  /// A ghost over the page (blurred, drifting in) rather than one set in a section.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final radius = BorderRadius.circular(VesperMetrics.radiusCard);

    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: VesperColors.elevated.withValues(alpha: surfaceOpacity),
        borderRadius: radius,
        border: Border.all(color: VesperColors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(VesperMetrics.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(title: otherTitle, when: otherWhen, onOpen: onOpenOther),
            const SizedBox(height: VesperMetrics.s3),
            LayoutBuilder(
              builder: (context, box) {
                final now = _QuoteBlock(label: 'Now', quote: nowQuote);
                final then = _QuoteBlock(label: 'Then', quote: thenQuote);
                if (box.maxWidth < 300) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      then,
                      const SizedBox(height: VesperMetrics.s3),
                      now,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: then),
                    const SizedBox(width: VesperMetrics.s4),
                    Expanded(child: now),
                  ],
                );
              },
            ),
            if (explanation.trim().isNotEmpty) ...[
              const SizedBox(height: VesperMetrics.s3),
              Text(explanation.trim(), style: type.caption),
            ],
            if (onDismiss != null || onResolve != null) ...[
              const SizedBox(height: VesperMetrics.s4),
              Wrap(
                spacing: VesperMetrics.s2,
                runSpacing: VesperMetrics.s2,
                children: [
                  if (onDismiss != null) QuietButton(label: 'Dismiss', onPressed: onDismiss),
                  if (onResolve != null)
                    QuietButton(label: 'Resolved \u2014 I changed my mind', onPressed: onResolve),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    Widget card = floating
        ? ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: body,
            ),
          )
        : body;

    card = Semantics(
      container: true,
      label: semanticLabel ?? 'A memory that disagrees: $otherTitle',
      child: card,
    );
    if (!floating || reducedMotion) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: driftDuration,
      curve: VesperMetrics.standardCurve,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: driftFrom * (1 - t), child: child),
      ),
      child: card,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.when, required this.onOpen});

  final String title;
  final String when;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: type.cardTitle.copyWith(fontSize: 16),
        ),
        Text(when, style: type.caption),
      ],
    );
    if (onOpen == null) return text;
    return Pressable(
      onTap: onOpen,
      semanticLabel: 'Open the other memory: $title',
      builder: (context, state) => text,
    );
  }
}

class _QuoteBlock extends StatelessWidget {
  const _QuoteBlock({required this.label, required this.quote});

  final String label;
  final GhostQuote quote;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final body = type.body.copyWith(color: VesperColors.textStrong);
    final marked = body.copyWith(
      color: VesperColors.textPrimary,
      decoration: TextDecoration.underline,
      decorationColor: VesperColors.accent.withValues(alpha: 0.8),
      decorationThickness: 1.5,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: type.caption),
        const SizedBox(height: VesperMetrics.s1),
        Text.rich(
          TextSpan(
            style: body,
            children: [
              TextSpan(text: quote.before),
              TextSpan(text: quote.span, style: marked),
              TextSpan(text: quote.after),
            ],
          ),
        ),
      ],
    );
  }
}
