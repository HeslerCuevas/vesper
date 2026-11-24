import 'package:material_ui/material_ui.dart';

import 'pressable.dart';
import 'vesper_colors.dart';
import 'vesper_icons.dart';
import 'vesper_metrics.dart';
import 'vesper_typography.dart';

/// The primary Capture button: the deeper terracotta fill with a white label (5.05:1),
/// the only filled control in the app.
class CaptureButton extends StatelessWidget {
  const CaptureButton({
    required this.onPressed,
    this.height = VesperMetrics.searchHeight,
    this.expand = false,
    this.label = 'Capture',
    super.key,
  });

  final VoidCallback? onPressed;
  final double height;

  /// Fill the available width (phone capture card).
  final bool expand;
  final String label;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      builder: (context, state) {
        final fill = Color.alphaBlend(
          VesperColors.canvas.withValues(alpha: state.pressed ? 0.18 : 0),
          VesperColors.accentFill,
        );
        return AnimatedContainer(
          duration: VesperMetrics.micro,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s4),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                VesperIcons.capture,
                size: VesperMetrics.iconSmall,
                color: VesperColors.onAccentFill,
              ),
              const SizedBox(width: VesperMetrics.s2),
              Text(
                label,
                style: type.label.copyWith(
                  color: VesperColors.onAccentFill,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
