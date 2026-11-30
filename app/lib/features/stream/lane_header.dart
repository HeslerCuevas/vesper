import 'package:material_ui/material_ui.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'stream_providers.dart';

/// The header of a lane above the stream ("Expiring", "Pinned"): a chevron, the lane's name
/// and how many cards it holds. Pressing it folds or unfolds the lane (spec 03, 6.1 and 7.1).
/// Sentence case and quiet: no caps, no badge.
class LaneHeader extends StatelessWidget {
  const LaneHeader({
    required this.lane,
    required this.count,
    required this.folded,
    required this.onToggle,
    super.key,
  });

  final StreamLane lane;
  final int count;
  final bool folded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final countLabel = '$count ${count == 1 ? 'memory' : 'memories'}';
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s3),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          expanded: !folded,
          child: Pressable(
            onTap: onToggle,
            semanticLabel: '${lane.label}, $countLabel, ${folded ? 'folded' : 'open'}',
            builder: (context, state) => Padding(
              padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s1),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    folded ? VesperIcons.laneClosed : VesperIcons.laneOpen,
                    size: VesperMetrics.iconSmall,
                    color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
                  ),
                  const SizedBox(width: VesperMetrics.s2),
                  Text(
                    lane.label,
                    style: type.label.copyWith(
                      color: lane == StreamLane.expiring
                          ? VesperColors.accentText
                          : VesperColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: VesperMetrics.s2),
                  Text(countLabel, style: type.caption),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
