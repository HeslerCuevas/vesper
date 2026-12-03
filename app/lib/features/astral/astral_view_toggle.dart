import 'package:material_ui/material_ui.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// The two ways to look at the Astral Sea.
enum AstralView {
  /// The interactive constellation map.
  map('Map'),

  /// A card for each constellation, with a jump to it on the map.
  clusters('Clusters');

  const AstralView(this.label);

  final String label;
}

/// The segmented control under the search bar: `Map` or `Clusters`.
class AstralViewToggle extends StatelessWidget {
  const AstralViewToggle({required this.view, required this.onChanged, super.key});

  final AstralView view;
  final ValueChanged<AstralView> onChanged;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    Widget segment(AstralView v) {
      final active = v == view;
      return Expanded(
        child: Pressable(
          onTap: () => onChanged(v),
          selected: active,
          semanticLabel: v == AstralView.map ? 'Constellation map' : 'Cluster cards',
          radius: VesperMetrics.radiusControl,
          builder: (context, state) => AnimatedContainer(
            duration: VesperMetrics.micro,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active
                  ? VesperColors.canvas
                  : (state.hovered ? VesperColors.surface : VesperColors.elevated),
              borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
            ),
            child: Text(
              v.label,
              style: type.label.copyWith(
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? VesperColors.textPrimary : VesperColors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: VesperColors.elevated,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl + 2),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(children: [for (final v in AstralView.values) segment(v)]),
      ),
    );
  }
}
