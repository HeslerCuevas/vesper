import 'package:material_ui/material_ui.dart';

import 'pressable.dart';
import 'vesper_colors.dart';
import 'vesper_metrics.dart';
import 'vesper_typography.dart';

/// A secondary action: a hairline outline, an optional Lucide icon and a short label.
/// Used for Edit, Save and Cancel; the terracotta fill is reserved for Capture.
class QuietButton extends StatelessWidget {
  const QuietButton({required this.label, required this.onPressed, this.icon, super.key});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s3 + 2),
        decoration: BoxDecoration(
          color: state.hovered ? VesperColors.elevated : VesperColors.canvas,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: VesperMetrics.iconSmall, color: VesperColors.textPrimary),
              const SizedBox(width: VesperMetrics.s2),
            ],
            Text(label, style: type.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
