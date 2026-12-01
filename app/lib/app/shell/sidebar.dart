import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/notifications/notification_center.dart';
import '../../features/stream/card_text.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../providers.dart';
import '../sections.dart';
import 'brand_lockup.dart';
import 'sound_toggle.dart';

/// The 232 dp desktop sidebar: lockup, navigation with a 2 dp terracotta indicator,
/// recent memories, and the private-space footer.
class VesperSidebar extends ConsumerWidget {
  const VesperSidebar({
    required this.currentIndex,
    required this.onSelect,
    required this.onOpenCard,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onOpenCard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final recent = ref.watch(allCardsProvider).value ?? const [];
    return Container(
      width: VesperMetrics.sidebarWidth,
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: VesperColors.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(
        VesperMetrics.s4,
        VesperMetrics.s5,
        VesperMetrics.s4,
        VesperMetrics.s5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(VesperMetrics.s2, 0, 0, VesperMetrics.s4),
            child: Row(
              children: [
                Expanded(
                  // Scales down only when large text leaves less room than the lockup needs.
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(fit: BoxFit.scaleDown, child: BrandLockup()),
                  ),
                ),
                SoundToggle(),
                NotificationBell(),
              ],
            ),
          ),
          for (final (i, section) in VesperSections.all.indexed)
            _SidebarTile(
              icon: section.icon,
              label: section.label,
              selected: i == currentIndex,
              onTap: () => onSelect(i),
            ),
          const SizedBox(height: VesperMetrics.s4),
          const Divider(),
          const SizedBox(height: VesperMetrics.s3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s3),
            child: Text('Recent', style: type.caption),
          ),
          const SizedBox(height: VesperMetrics.s2),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final card in recent.take(3))
                  _SidebarTile(
                    icon: isVoiceCard(card) ? VesperIcons.voice : VesperIcons.note,
                    label: cardTitle(card),
                    compact: true,
                    onTap: () => onOpenCard(card.id),
                  ),
              ],
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VesperMetrics.s2,
              VesperMetrics.s4,
              VesperMetrics.s2,
              0,
            ),
            child: Row(
              children: [
                const Icon(
                  VesperIcons.privateSpace,
                  size: VesperMetrics.iconMedium,
                  color: VesperColors.textPrimary,
                ),
                const SizedBox(width: VesperMetrics.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Private space',
                        style: type.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      Text('Only you can see this', style: type.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  /// Recent items: muted, top-aligned icon, one line with an ellipsis.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final color = selected ? VesperColors.textPrimary : VesperColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: selected ? VesperColors.elevated : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            hoverColor: VesperColors.surface,
            child: Stack(
              children: [
                if (selected)
                  Positioned(
                    left: 0,
                    top: 10,
                    bottom: 10,
                    child: Container(
                      width: VesperMetrics.navIndicatorWidth,
                      decoration: BoxDecoration(
                        color: VesperColors.accent,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: VesperMetrics.s3,
                    vertical: compact ? 7 : 10,
                  ),
                  child: Row(
                    crossAxisAlignment: compact
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: compact ? 2 : 0),
                        child: SizedBox(
                          width: VesperMetrics.iconMedium,
                          child: Icon(
                            icon,
                            size: compact ? VesperMetrics.iconSmall : VesperMetrics.iconMedium,
                            color: selected ? VesperColors.accentText : color,
                          ),
                        ),
                      ),
                      const SizedBox(width: VesperMetrics.s3),
                      Expanded(
                        child: Text(
                          label,
                          style: type.label.copyWith(
                            color: color,
                            fontWeight: compact ? FontWeight.w400 : FontWeight.w500,
                            height: compact ? 20 / 14 : 20 / 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
