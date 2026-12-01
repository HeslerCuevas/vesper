import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/motion.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../actions/action_providers.dart';

/// The `Undo` bar: for five seconds after any change made in the Grimoire it says what
/// happened ("Marked done") and offers `Undo`, which sends the compensating command (spec 05,
/// Requirement 4.2). It takes itself away when the time is up, without a timer: an animation
/// counts the remaining time down.
///
/// It is not a dialog and asks nothing. It sits at the foot of the Grimoire, clear of the
/// bottom navigation on a phone.
class UndoBar extends ConsumerWidget {
  const UndoBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offer = ref.watch(latestUndoOfferProvider);
    if (offer == null || !offer.canUndo(clock.now())) return const SizedBox.shrink();
    return _Bar(key: ValueKey(offer.undoes), offer: offer);
  }
}

class _Bar extends ConsumerStatefulWidget {
  const _Bar({required this.offer, super.key});

  final UndoOffer offer;

  @override
  ConsumerState<_Bar> createState() => _BarState();
}

class _BarState extends ConsumerState<_Bar> with SingleTickerProviderStateMixin {
  late final AnimationController _countdown;

  @override
  void initState() {
    super.initState();
    final left = widget.offer.until.difference(clock.now());
    _countdown =
        AnimationController(
          vsync: this,
          duration: left > Duration.zero ? left : const Duration(milliseconds: 1),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) setState(() {});
        });
    if (left > Duration.zero) _countdown.forward();
  }

  @override
  void dispose() {
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.offer.canUndo(clock.now())) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    return Semantics(
      liveRegion: true,
      child: AnimatedSwitcher(
        duration: reduced ? Duration.zero : VesperMetrics.micro,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.fromLTRB(
            VesperMetrics.s4,
            VesperMetrics.s2,
            VesperMetrics.s2,
            VesperMetrics.s2,
          ),
          decoration: BoxDecoration(
            color: VesperColors.elevated,
            borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
            border: Border.all(color: VesperColors.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  widget.offer.message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label,
                ),
              ),
              const SizedBox(width: VesperMetrics.s3),
              ActionControlButton(
                label: 'Undo',
                icon: VesperIcons.undo,
                semanticLabel: 'Undo: ${widget.offer.message}',
                onPressed: () =>
                    ref.read(actionItemsControllerProvider.notifier).undo(widget.offer.itemId),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
