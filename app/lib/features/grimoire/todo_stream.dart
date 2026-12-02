import 'package:clock/clock.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey, TextInputAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/cards/capture_draft.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../actions/action_providers.dart';
import 'grimoire_providers.dart';
import 'task_row.dart';

/// The Living To-Do stream: open tasks grouped into **Today** (due today or overdue),
/// **Upcoming** and **Someday**, with a collapsible "Done today" footer. The groups come
/// from the minute clock, so they roll over at local midnight (spec 05, Requirement 3).
class TodoStream extends ConsumerWidget {
  const TodoStream({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final groups = ref.watch(todoGroupsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: Text('To do', style: type.cardTitle)),
            ),
            const AddTaskButton(),
          ],
        ),
        const AddTaskField(),
        const SizedBox(height: VesperMetrics.s2),
        if (groups.openCount == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s3),
            child: Text(
              'Nothing waiting. Tasks found in your memories will gather here.',
              style: type.body,
            ),
          ),
        _Group(title: 'Today', items: groups.today, steps: groups.todaySteps),
        _Group(title: 'Upcoming', items: groups.upcoming, steps: groups.upcomingSteps),
        _Group(title: 'Someday', items: groups.someday),
        if (groups.doneToday.isNotEmpty) _DoneToday(items: groups.doneToday),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.items, this.steps = const []});

  final String title;
  final List<ActionItem> items;

  /// Scheduled micro-steps that fall in this group, in time order.
  final List<CalendarEntry> steps;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && steps.isEmpty) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: VesperMetrics.s3),
        Row(
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: type.label.copyWith(
                  color: title == 'Today' ? VesperColors.accentText : VesperColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: VesperMetrics.s2),
            Text('${items.length + steps.length}', style: type.caption),
          ],
        ),
        for (final item in items) ...[
          const Divider(height: 1, thickness: 1, color: VesperColors.hairline),
          TaskRow(
            key: ValueKey('todo_${item.id}'),
            item: item,
            dense: true,
            sayUndated: title != 'Someday',
          ),
        ],
        for (final entry in steps) ...[
          const Divider(height: 1, thickness: 1, color: VesperColors.hairline),
          StepRow(key: ValueKey('todo_step_${entry.key}'), entry: entry, showDay: true),
        ],
      ],
    );
  }
}

/// "Done today": folded by default, each finished task with `Undo`.
class _DoneToday extends StatefulWidget {
  const _DoneToday({required this.items});

  final List<ActionItem> items;

  @override
  State<_DoneToday> createState() => _DoneTodayState();
}

class _DoneTodayState extends State<_DoneToday> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: VesperMetrics.s4),
        const Divider(height: 1, thickness: 1, color: VesperColors.hairline),
        Semantics(
          expanded: _open,
          child: Pressable(
            onTap: () => setState(() => _open = !_open),
            semanticLabel: 'Done today, ${widget.items.length}, ${_open ? 'open' : 'folded'}',
            builder: (context, state) => Padding(
              padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s3),
              child: Row(
                children: [
                  Icon(
                    _open ? VesperIcons.laneOpen : VesperIcons.laneClosed,
                    size: VesperMetrics.iconSmall,
                    color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
                  ),
                  const SizedBox(width: VesperMetrics.s2),
                  Text('Done today', style: type.label),
                  const SizedBox(width: VesperMetrics.s2),
                  Text('${widget.items.length}', style: type.caption),
                ],
              ),
            ),
          ),
        ),
        if (_open)
          for (final item in widget.items) DoneRow(key: ValueKey('done_${item.id}'), item: item),
      ],
    );
  }
}

/// Whether the "Add task" field is open.
class _AddTaskOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool value}) => state = value;
}

final _addTaskOpenProvider = NotifierProvider<_AddTaskOpen, bool>(_AddTaskOpen.new);

/// The optional "Add task" affordance. It is never the only way tasks appear (spec 05,
/// Requirement 4.3): most come from the memories themselves.
class AddTaskButton extends ConsumerWidget {
  const AddTaskButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ActionControlButton(
    label: 'Add task',
    icon: VesperIcons.addTask,
    semanticLabel: 'Add a task',
    onPressed: () => ref.read(_addTaskOpenProvider.notifier).set(value: true),
  );
}

/// One line to type a task into. Enter keeps it as a note in the vault (a task always
/// belongs to a memory) with the task attached, and it appears under Someday until it is
/// given a date. Escape closes the line.
class AddTaskField extends ConsumerStatefulWidget {
  const AddTaskField({super.key});

  @override
  ConsumerState<AddTaskField> createState() => _AddTaskFieldState();
}

class _AddTaskFieldState extends ConsumerState<AddTaskField> {
  final _controller = TextEditingController();
  final _focus = FocusNode(debugLabel: 'add task');

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit(String text) async {
    final title = text.trim();
    if (title.isEmpty) return;
    _controller.clear();
    ref.read(_addTaskOpenProvider.notifier).set(value: false);
    final card = await ref.read(cardRepositoryProvider).insertCapture(CaptureDraft(text: title));
    await ref
        .read(actionItemRepositoryProvider)
        .addUserTaskIfNone(cardId: card.id, title: title, now: clock.now());
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(_addTaskOpenProvider)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: VesperMetrics.s2),
      child: Focus(
        onKeyEvent: (node, event) {
          if (event.logicalKey == LogicalKeyboardKey.escape) {
            ref.read(_addTaskOpenProvider.notifier).set(value: false);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: SizedBox(
          height: VesperMetrics.inputHeight,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: _submit,
            decoration: const InputDecoration(
              hintText: 'What needs doing?',
              contentPadding: EdgeInsets.symmetric(horizontal: VesperMetrics.s4),
            ),
          ),
        ),
      ),
    );
  }
}
