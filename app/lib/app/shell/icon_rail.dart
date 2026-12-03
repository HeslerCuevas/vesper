import 'package:material_ui/material_ui.dart';

import '../../features/notifications/notification_center.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../sections.dart';
import 'brand_lockup.dart';
import 'sound_toggle.dart';

/// The 72 dp icon rail for tablets: brand mark, one icon per destination, and a
/// 2 dp terracotta indicator on the selected one.
class VesperIconRail extends StatelessWidget {
  const VesperIconRail({required this.currentIndex, required this.onSelect, super.key});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const double width = 72;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    decoration: const BoxDecoration(
      border: Border(right: BorderSide(color: VesperColors.hairline)),
    ),
    padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s5),
    child: Column(
      children: [
        const BrandMark(),
        const SizedBox(height: VesperMetrics.s2),
        const NotificationBell(),
        const SoundToggle(),
        const SizedBox(height: VesperMetrics.s4),
        for (final (i, section) in VesperSections.all.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: VesperMetrics.s1),
            child: Tooltip(
              message: section.label,
              // The Semantics below already names the destination; the tooltip would say it twice.
              excludeFromSemantics: true,
              child: Semantics(
                button: true,
                selected: i == currentIndex,
                label: section.label,
                excludeSemantics: true,
                child: Material(
                  color: i == currentIndex ? VesperColors.elevated : Colors.transparent,
                  borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
                  child: InkWell(
                    onTap: () => onSelect(i),
                    borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
                    hoverColor: VesperColors.surface,
                    child: SizedBox(
                      width: VesperMetrics.minTouchTarget,
                      height: VesperMetrics.minTouchTarget,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (i == currentIndex)
                            Positioned(
                              left: 0,
                              top: 14,
                              bottom: 14,
                              child: Container(
                                width: VesperMetrics.navIndicatorWidth,
                                color: VesperColors.accent,
                              ),
                            ),
                          Icon(
                            section.icon,
                            size: VesperMetrics.iconMedium,
                            color: i == currentIndex
                                ? VesperColors.accentText
                                : VesperColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
