import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../stream/memory_detail.dart';

/// The inspection view on expanded and large layouts: a persistent right-hand pane showing
/// the selected memory (420 dp, and 480 dp from 1440 dp), or a quiet line while none is open.
///
/// A new memory slides in over 240 ms (instantly under reduced motion). On tablets the same
/// content opens as a draggable sheet and on phones as a full-screen route, both opened
/// through `InspectionActions`.
class InspectionView extends ConsumerWidget {
  const InspectionView({super.key});

  /// The pane's width on [breakpoint].
  static double widthFor(Breakpoint breakpoint) => breakpoint == Breakpoint.large
      ? VesperMetrics.drawerWidthLarge
      : VesperMetrics.drawerWidthExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final selected = ref.watch(selectedCardIdProvider);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    return Container(
      width: widthFor(Breakpoint.of(context)),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: VesperColors.hairline)),
      ),
      child: AnimatedSwitcher(
        duration: reduced ? Duration.zero : VesperMetrics.standard,
        switchInCurve: VesperMetrics.standardCurve,
        switchOutCurve: VesperMetrics.standardCurve,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: selected == null
            ? Padding(
                key: const ValueKey('inspection-empty'),
                padding: const EdgeInsets.all(VesperMetrics.drawerPadding),
                child: Text('Choose a memory to read it here.', style: type.body),
              )
            : MemoryDetail(key: ValueKey(selected), cardId: selected),
      ),
    );
  }
}
