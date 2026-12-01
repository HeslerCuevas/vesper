import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/actions/action_command_bus.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../actions/action_providers.dart';
import '../actions/action_text.dart';
import 'micro_step_controller.dart';

/// The micro-step part of a goal (spec 05, Requirement 5), shown under the goal wherever it
/// is listed: the Grimoire's rows and the inspection drawer.
///
/// - A goal with no steps offers "Split into micro-steps".
/// - Steps waiting to be placed (the crew's own, or the ones just proposed) are listed at
///   once with "One a day" or "All today" and "Schedule steps".
/// - Placed steps are listed with their time and a tick for each.
/// - When every step is done it asks "Complete the parent goal?".
class GoalStepsPanel extends ConsumerWidget {
  const GoalStepsPanel({required this.item, super.key});

  final ActionItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!item.isGoal || !item.isPending) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final now = ref.watch(nowProvider);
    final split = ref.watch(microStepSplitterProvider(item.id));
    final controller = ref.read(microStepSplitterProvider(item.id).notifier);
    final deferred = ref.watch(deferredGoalPromptsProvider).contains(item.id);
    final steps = item.microSteps;
    final waiting = [
      for (final s in steps)
        if (s.scheduledSlot == null && !s.completed) s,
    ];
    final allDone = steps.isNotEmpty && steps.every((s) => s.completed);
    // Steps to propose: the service's or the template's, else the goal's own unplaced ones.
    final proposed = split.titles.isNotEmpty && steps.isEmpty
        ? split.titles
        : [for (final s in waiting) s.title];
    final scheduling = split.status == SplitStatus.scheduling;

    return Padding(
      padding: const EdgeInsets.only(top: VesperMetrics.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (steps.isNotEmpty) ...[
            for (final step in steps) _StepLine(item: item, step: step, now: now),
            const SizedBox(height: VesperMetrics.s2),
          ],
          if (allDone && !deferred)
            _CompletePrompt(item: item)
          else if (proposed.isNotEmpty) ...[
            if (steps.isEmpty) ...[
              Text(
                split.source == StepSource.local ? 'Suggested steps' : 'Proposed steps',
                style: type.label,
              ),
              const SizedBox(height: VesperMetrics.s1),
              for (final title in proposed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(title, style: type.body.copyWith(fontSize: 14)),
                ),
              const SizedBox(height: VesperMetrics.s2),
            ] else
              Text(
                waiting.length == 1
                    ? 'One step is not on the calendar yet.'
                    : '${waiting.length} steps are not on the calendar yet.',
                style: type.caption,
              ),
            Wrap(
              spacing: VesperMetrics.s2,
              runSpacing: VesperMetrics.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionControlButton(
                  label: 'One a day',
                  selected: split.spread == Spread.oneDaily,
                  semanticLabel: 'Place one step a day',
                  onPressed: () => controller.setSpread(Spread.oneDaily),
                ),
                ActionControlButton(
                  label: 'All today',
                  selected: split.spread == Spread.allToday,
                  semanticLabel: 'Place all steps today',
                  onPressed: () => controller.setSpread(Spread.allToday),
                ),
                ActionControlButton(
                  label: scheduling ? 'Scheduling' : 'Schedule steps',
                  icon: VesperIcons.dueDate,
                  semanticLabel: 'Schedule the steps of ${item.title}',
                  onPressed: scheduling ? null : () => controller.accept(item),
                ),
                if (steps.isEmpty)
                  ActionControlButton(label: 'Not now', onPressed: controller.cancel),
              ],
            ),
          ] else if (steps.isEmpty)
            Wrap(
              spacing: VesperMetrics.s2,
              children: [
                ActionControlButton(
                  label: split.status == SplitStatus.loading
                      ? 'Finding steps'
                      : 'Split into micro-steps',
                  icon: VesperIcons.microSteps,
                  semanticLabel: 'Split into micro-steps: ${item.title}',
                  onPressed: split.status == SplitStatus.loading
                      ? null
                      : () => controller.propose(item),
                ),
              ],
            ),
          if (split.notice != null)
            Padding(
              padding: const EdgeInsets.only(top: VesperMetrics.s2),
              child: Text(split.notice!, style: type.caption),
            ),
        ],
      ),
    );
  }
}

/// One step of a goal: its ring, its words and when it is placed.
class _StepLine extends ConsumerWidget {
  const _StepLine({required this.item, required this.step, required this.now});

  final ActionItem item;
  final MicroStep step;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final slot = step.scheduledSlot;
    final missed = !step.completed && slot != null && slot.isBefore(now);
    final when = step.completed
        ? 'Done'
        : slot == null
        ? 'Someday'
        : missed
        ? 'Missed'
        : dueSentence(slot, DueGranularity.time, now: now);
    final base = type.body.copyWith(fontSize: 14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: step.completed ? 'Reopen step: ${step.title}' : 'Mark step done: ${step.title}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => ref
                  .read(actionItemsControllerProvider.notifier)
                  .send(
                    item,
                    step.completed
                        ? UncompleteMicroStep(
                            commandId: ActionCommandIds.next(),
                            itemId: item.id,
                            stepId: step.id,
                          )
                        : CompleteMicroStep(
                            commandId: ActionCommandIds.next(),
                            itemId: item.id,
                            stepId: step.id,
                          ),
                  ),
              child: Padding(
                padding: const EdgeInsets.only(right: VesperMetrics.s2, top: 2, bottom: 2),
                child: Icon(
                  step.completed ? VesperIcons.taskDone : VesperIcons.taskOpen,
                  size: VesperMetrics.iconSmall,
                  color: step.completed ? VesperColors.textSecondary : VesperColors.textPrimary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              step.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: step.completed ? struck(base) : base,
            ),
          ),
          const SizedBox(width: VesperMetrics.s2),
          Text(
            when,
            style: type.caption.copyWith(
              color: missed ? VesperColors.accentText : VesperColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Complete the parent goal?" once every step is done (Requirement 5.4).
class _CompletePrompt extends ConsumerWidget {
  const _CompletePrompt({required this.item});

  final ActionItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(liveRegion: true, child: Text('Complete the parent goal?', style: type.label)),
        const SizedBox(height: VesperMetrics.s1),
        Text('Every step of "${item.title}" is done.', style: type.caption),
        const SizedBox(height: VesperMetrics.s2),
        Wrap(
          spacing: VesperMetrics.s2,
          runSpacing: VesperMetrics.s2,
          children: [
            ActionControlButton(
              label: 'Complete goal',
              icon: VesperIcons.done,
              semanticLabel: 'Complete the goal: ${item.title}',
              onPressed: () => ref.read(actionItemsControllerProvider.notifier).markDone(item),
            ),
            ActionControlButton(
              label: 'Not yet',
              semanticLabel: 'Keep the goal open: ${item.title}',
              onPressed: () => ref.read(deferredGoalPromptsProvider.notifier).defer(item.id),
            ),
          ],
        ),
      ],
    );
  }
}
