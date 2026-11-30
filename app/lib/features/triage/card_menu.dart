import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../expiry/expiry_controls.dart';
import '../expiry/expiry_providers.dart';
import 'menu_anchor.dart';
import 'triage_actions.dart';

/// The menu's pin choice, so it can sit among the expiry presets as one Object.
enum CardMenuChoice { togglePin }

/// Opens the quiet menu of card [cardId], hanging from [context]'s widget: Pin or Unpin, then
/// the expiry presets (`2h`, `24h`, `7d`, `Never`). A choice is applied on the spot.
Future<void> showCardMenu(BuildContext context, WidgetRef ref, String cardId) async {
  final position = menuPositionFor(context, below: true);
  if (position == null) return;
  // Read before the menu opens: the button that opened it disappears when the pointer leaves
  // the card, and a disposed widget's ref must not be used.
  final actions = ref.read(expiryActionsProvider);
  final triage = ref.read(cardTriageProvider);
  final pinned = triage.isPinned(cardId);
  final type = VesperTypography.of(context);
  final picked = await showMenu<Object>(
    context: context,
    position: position,
    items: [
      PopupMenuItem<Object>(
        value: CardMenuChoice.togglePin,
        height: 40,
        child: Row(
          children: [
            Icon(
              pinned ? VesperIcons.unpin : VesperIcons.pin,
              size: VesperMetrics.iconSmall,
              color: pinned ? VesperColors.textSecondary : VesperColors.accent,
            ),
            const SizedBox(width: VesperMetrics.s2),
            Text(
              pinned ? 'Unpin' : 'Pin',
              style: type.body.copyWith(color: VesperColors.textPrimary),
            ),
          ],
        ),
      ),
      const PopupMenuDivider(height: 8),
      ...expiryMenuItems(context),
    ],
  );
  if (picked == CardMenuChoice.togglePin) await triage.togglePin(cardId);
  if (picked is ExpiryPreset) await actions.apply(cardId, picked);
}

/// The card's menu button. It appears only while the card is hovered or has keyboard focus,
/// so a resting card shows no controls (design system: calm cards).
class CardMenuButton extends ConsumerWidget {
  const CardMenuButton({required this.cardId, super.key});

  final String cardId;

  static const double size = 28;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Builder(
    builder: (anchor) => Pressable(
      onTap: () => showCardMenu(anchor, ref, cardId),
      semanticLabel: 'More about this memory',
      radius: VesperMetrics.radiusControl,
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: state.hovered ? VesperColors.canvas : VesperColors.elevated,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Icon(
          VesperIcons.more,
          size: VesperMetrics.iconSmall,
          color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
        ),
      ),
    ),
  );
}
