import 'package:material_ui/material_ui.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'astral_scene.dart';

/// A scrolling row of filter pills under the view toggle: `All` and one pill for each
/// constellation. A tap glides the camera to that constellation and holds the view to it.
class AstralClusterPills extends StatelessWidget {
  const AstralClusterPills({
    required this.scene,
    required this.active,
    required this.onSelect,
    super.key,
  });

  final AstralScene scene;

  /// The chosen constellation, or null for all.
  final int? active;

  /// Called with a constellation index, or null for `All`.
  final ValueChanged<int?> onSelect;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    Widget pill({
      required String label,
      required bool selected,
      required VoidCallback onTap,
      String? count,
      String? semanticLabel,
    }) => Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: semanticLabel ?? label,
      radius: VesperMetrics.radiusControl * 2,
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? VesperColors.elevated
              : (state.hovered ? VesperColors.surface : VesperColors.canvas),
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl * 2),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: type.label.copyWith(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? VesperColors.textPrimary : VesperColors.textSecondary,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: VesperMetrics.s2),
              Text(count, style: type.caption),
            ],
          ],
        ),
      ),
    );

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          pill(label: 'All', selected: active == null, onTap: () => onSelect(null)),
          for (var c = 0; c < scene.clusters.length; c++) ...[
            const SizedBox(width: VesperMetrics.s2),
            pill(
              label: scene.clusterName(c),
              count: '${scene.clusters[c].count}',
              selected: active == c,
              semanticLabel: '${scene.clusterName(c)}, ${scene.clusters[c].count} memories',
              onTap: () => onSelect(c),
            ),
          ],
        ],
      ),
    );
  }
}
