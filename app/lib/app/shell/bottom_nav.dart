import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../sections.dart';

/// Translucent bottom navigation for phones: four destinations, 20 dp Lucide icons
/// with 12 dp labels, terracotta text only on the active one.
class VesperBottomNav extends StatelessWidget {
  const VesperBottomNav({required this.currentIndex, required this.onSelect, super.key});

  /// Index into [VesperSections.all]. Settings (4) highlights nothing.
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: VesperMetrics.surfaceBlurSigma,
          sigmaY: VesperMetrics.surfaceBlurSigma,
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            VesperMetrics.s2,
            VesperMetrics.s2,
            VesperMetrics.s2,
            bottom + VesperMetrics.s2,
          ),
          decoration: BoxDecoration(
            color: VesperColors.canvas.withValues(alpha: 0.88),
            border: const Border(top: BorderSide(color: VesperColors.hairline)),
          ),
          child: Row(
            children: [
              for (final (i, section) in VesperSections.bottomBar.indexed)
                Expanded(
                  child: _BottomNavItem(
                    section: section,
                    selected: i == currentIndex,
                    style: type.caption,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.section,
    required this.selected,
    required this.style,
    required this.onTap,
  });

  final VesperSection section;
  final bool selected;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? VesperColors.accentText : VesperColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: section.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: VesperMetrics.minTouchTarget),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(section.icon, size: VesperMetrics.iconMedium, color: color),
              const SizedBox(height: VesperMetrics.s1),
              Text(
                section.label,
                style: style.copyWith(color: color),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
