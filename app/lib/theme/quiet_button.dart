import 'package:material_ui/material_ui.dart';

import 'pressable.dart';
import 'vesper_colors.dart';
import 'vesper_metrics.dart';
import 'vesper_motion.dart';
import 'vesper_typography.dart';

/// A secondary action: a hairline outline, an optional Lucide icon and a short label.
/// Used for Edit, Save and Cancel; the terracotta fill is reserved for Capture.
class QuietButton extends StatelessWidget {
  const QuietButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
    this.expand = false,
    this.animateLabel = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// A longer name for assistive technology when [label] is a short form.
  final String? semanticLabel;

  /// Fill the width it is given and centre the label, for a row of equal buttons. The label
  /// never wraps: it is cut with an ellipsis before it can.
  final bool expand;

  /// A label that changes with the state of what it controls (Pin and Unpin) fades to its
  /// replacement instead of snapping.
  final bool animateLabel;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final labelStyle = type.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600);
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        height: 36,
        alignment: expand ? Alignment.center : null,
        padding: EdgeInsets.symmetric(horizontal: expand ? VesperMetrics.s2 : VesperMetrics.s3 + 2),
        decoration: BoxDecoration(
          color: state.hovered ? VesperColors.elevated : VesperColors.canvas,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              IconSwap(icon!, size: VesperMetrics.iconSmall, color: VesperColors.textPrimary),
              const SizedBox(width: VesperMetrics.s2),
            ],
            if (expand)
              Flexible(
                child: animateLabel
                    ? LabelSwap(text: label, style: labelStyle, maxLines: 1)
                    : Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle,
                      ),
              )
            else if (animateLabel)
              LabelSwap(text: label, style: labelStyle)
            else
              Text(label, style: labelStyle),
          ],
        ),
      ),
    );
  }
}
