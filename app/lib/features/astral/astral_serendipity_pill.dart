import 'package:material_ui/material_ui.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// The Serendipity pill (spec 04, task 10): "today's pairing is ready", as a button that sits
/// above the bottom bar and the memory preview, never over them. A small terracotta dot says
/// something new has washed up.
class AstralSerendipityPill extends StatelessWidget {
  const AstralSerendipityPill({required this.onOpen, super.key});

  final VoidCallback onOpen;

  /// What a screen reader says.
  static const semanticLabel = "Today's Serendipity pairing";

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Pressable(
      onTap: onOpen,
      semanticLabel: semanticLabel,
      radius: 20,
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        height: 40,
        padding: const EdgeInsets.only(left: VesperMetrics.s3, right: VesperMetrics.s4),
        decoration: BoxDecoration(
          color: state.hovered ? VesperColors.elevated : VesperColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              VesperIcons.brand,
              size: VesperMetrics.iconSmall,
              color: VesperColors.accent,
            ),
            const SizedBox(width: VesperMetrics.s2),
            Text(
              'Serendipity',
              style: type.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: VesperMetrics.s2),
            const SizedBox.square(
              dimension: 6,
              child: DecoratedBox(
                decoration: BoxDecoration(color: VesperColors.accent, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
