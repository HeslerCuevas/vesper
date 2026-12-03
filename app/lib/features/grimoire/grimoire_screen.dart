import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/motion.dart';
import '../../app/sections.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'calendar_month.dart';
import 'day_panel.dart';
import 'grimoire_providers.dart';
import 'todo_stream.dart';
import 'undo_bar.dart';

/// The Temporal Grimoire (spec 05, task 2): the Smart Calendar and the Living To-Do stream
/// in one place, kept in step with the chips on the cards because both read the same
/// items and send the same commands.
///
/// - **Expanded and large:** two panes, the month grid on the left (60%) and the day panel
///   above the to-do stream on the right (40%). Opening a source card shows the inspection
///   pane at the far right.
/// - **Compact and medium:** one column, a week strip, the day list, then the to-do groups.
///   The month opens in a sheet.
class GrimoireScreen extends ConsumerWidget {
  const GrimoireScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bp = Breakpoint.of(context);
    final body = bp.hasSidebar ? const _TwoPane() : const _OneColumn();
    return Stack(
      children: [
        Positioned.fill(child: body),
        Positioned(
          left: VesperMetrics.s4,
          right: VesperMetrics.s4,
          bottom: VesperMetrics.s4 + (bp.isCompact ? MediaQuery.paddingOf(context).bottom : 0),
          child: const Align(alignment: Alignment.bottomCenter, child: UndoBar()),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(VesperSections.grimoire.heading, style: type.hero)),
        const SizedBox(height: VesperMetrics.s2),
        Text('Your memories, bound by day.', style: type.body),
      ],
    );
  }
}

class _TwoPane extends StatelessWidget {
  const _TwoPane();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: SingleChildScrollView(
              primary: false,
              padding: const EdgeInsets.fromLTRB(
                VesperMetrics.s10,
                VesperMetrics.s12,
                VesperMetrics.s8,
                VesperMetrics.s10,
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Hero(),
                  SizedBox(height: VesperMetrics.s8),
                  CalendarMonth(),
                ],
              ),
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1, color: VesperColors.hairline),
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              primary: false,
              padding: const EdgeInsets.fromLTRB(
                VesperMetrics.s6,
                VesperMetrics.s12,
                VesperMetrics.s6,
                96,
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DayPanel(),
                  SizedBox(height: VesperMetrics.s8),
                  TodoStream(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OneColumn extends ConsumerWidget {
  const _OneColumn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = Breakpoint.of(context).isCompact;
    final pad = compact ? VesperMetrics.s4 : VesperMetrics.s10;
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: VesperMetrics.contentMaxWidth),
          child: ListView(
            primary: true,
            padding: EdgeInsets.fromLTRB(
              pad,
              compact ? VesperMetrics.s6 : VesperMetrics.s12,
              pad,
              // Room for the bottom bar and the Undo bar.
              140,
            ),
            children: [
              const _Hero(),
              const SizedBox(height: VesperMetrics.s5),
              WeekStrip(onOpenMonth: () => _showMonth(context, ref)),
              const SizedBox(height: VesperMetrics.s5),
              const DayPanel(),
              const SizedBox(height: VesperMetrics.s8),
              const TodoStream(),
            ],
          ),
        ),
      ),
    );
  }

  void _showMonth(BuildContext context, WidgetRef ref) {
    final reduced = ref.read(motionPolicyProvider).isReduced;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: VesperColors.surface,
      barrierColor: VesperColors.scrim,
      sheetAnimationStyle: AnimationStyle(
        duration: reduced ? Duration.zero : VesperMetrics.standard,
        reverseDuration: reduced ? Duration.zero : VesperMetrics.standard,
        curve: VesperMetrics.standardCurve,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VesperMetrics.radiusCard)),
        side: BorderSide(color: VesperColors.hairline),
      ),
      builder: (sheet) => const _MonthSheet(),
    );
  }
}

/// The whole month in a sheet. Choosing a day closes it and shows that day.
class _MonthSheet extends ConsumerWidget {
  const _MonthSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(selectedDayProvider, (previous, next) {
      if (previous != next && Navigator.of(context).canPop()) Navigator.of(context).pop();
    });
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          VesperMetrics.s4,
          VesperMetrics.s5,
          VesperMetrics.s4,
          VesperMetrics.s5,
        ),
        child: const CalendarMonth(),
      ),
    );
  }
}
