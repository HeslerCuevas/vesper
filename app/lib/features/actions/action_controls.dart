import 'dart:async' show unawaited;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../fx/mist_text.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_motion.dart';
import '../../theme/vesper_typography.dart';
import '../expiry/expiry_controls.dart';
import '../inspection/inspection_widgets.dart';
import '../microsteps/goal_steps_panel.dart';
import '../stream/card_view_model.dart';
import 'action_providers.dart';
import 'action_text.dart';

// The controls for a card's tasks (spec 03, task 4.1): `Mark done`, a date control that
// offers `+1 day`, `+1 week` and "Pick date", `Dismiss`, `+N more` and a five second `Undo`.
// They live in the inspection drawer and appear on a card on hover or focus. A resting card
// never carries them (design system: no rows of pills).

/// A small outlined control, 28 dp tall: hairline border, no fill until hovered.
///
/// With [expand] it fills the width it is given, centres its label and matches a
/// `QuietButton` (36 dp tall), for a grid of equal buttons.
class ActionControlButton extends StatelessWidget {
  const ActionControlButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
    this.selected = false,
    this.expand = false,
    this.animateLabel = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? semanticLabel;

  /// A chosen option of a pair: a filled surface instead of the bare hairline.
  final bool selected;

  /// Fill the given width and match the 36 dp quiet button. The label is cut with an
  /// ellipsis before it can wrap.
  final bool expand;

  /// A label that changes with the state of the thing it controls (an expiry time) fades to its
  /// replacement instead of snapping.
  final bool animateLabel;

  static const double height = 28;

  /// The height when [expand] is on.
  static const double expandedHeight = 36;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final textStyle = expand
        ? type.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600)
        : type.label.copyWith(fontSize: 12, fontWeight: FontWeight.w500);
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        height: expand ? expandedHeight : height,
        alignment: expand ? Alignment.center : null,
        padding: EdgeInsets.symmetric(horizontal: expand ? VesperMetrics.s2 : VesperMetrics.s3),
        decoration: BoxDecoration(
          color: selected ? VesperColors.elevated : (state.hovered ? VesperColors.canvas : null),
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              IconSwap(
                icon!,
                size: expand ? VesperMetrics.iconSmall : 14,
                color: VesperColors.textPrimary,
              ),
              SizedBox(width: expand ? VesperMetrics.s2 : VesperMetrics.s1 + 2),
            ],
            if (expand)
              Flexible(
                child: animateLabel
                    ? LabelSwap(text: label, style: textStyle, maxLines: 1)
                    : Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle,
                      ),
              )
            else if (animateLabel)
              LabelSwap(text: label, style: textStyle)
            else
              Text(label, style: textStyle),
          ],
        ),
      ),
    );
  }
}

enum _Reschedule { plusDay, plusWeek, pickDate }

/// "Pick date" / "Reschedule": opens a calendar and moves [item] to the day chosen. A timed
/// task keeps its time of day. Nothing happens when the picker is dismissed.
Future<void> pickDateAndReschedule(BuildContext context, WidgetRef ref, ActionItem item) async {
  final now = clock.now();
  final today = DateTime(now.toLocal().year, now.toLocal().month, now.toLocal().day);
  final due = item.dueDate?.toLocal();
  final picked = await showDatePicker(
    context: context,
    initialDate: due != null && !due.isBefore(today) ? due : today,
    firstDate: today,
    lastDate: DateTime(today.year + 5, today.month, today.day),
  );
  if (picked == null) return;
  await ref
      .read(actionItemsControllerProvider.notifier)
      .reschedule(item, ActionDates.onDay(picked, item.dueDate, item.dueGranularity));
}

/// The date control of an item: its due date as a word ("Tomorrow"), opening a compact menu
/// with `+1 day`, `+1 week` and "Pick date". Nothing in it is required.
class DueDateControl extends ConsumerWidget {
  const DueDateControl({required this.item, super.key});

  final ActionItem item;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final box = context.findRenderObject();
    final overlay = Overlay.of(context).context.findRenderObject();
    if (box is! RenderBox || overlay is! RenderBox) return;
    final position = RelativeRect.fromRect(
      box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
      Offset.zero & overlay.size,
    );
    final pick = await showMenu<_Reschedule>(
      context: context,
      position: position,
      items: const [
        PopupMenuItem(value: _Reschedule.plusDay, child: Text('+1 day')),
        PopupMenuItem(value: _Reschedule.plusWeek, child: Text('+1 week')),
        PopupMenuItem(value: _Reschedule.pickDate, child: Text('Pick date')),
      ],
    );
    if (pick == null || !context.mounted) return;
    final controller = ref.read(actionItemsControllerProvider.notifier);
    switch (pick) {
      case _Reschedule.plusDay:
        await controller.snooze(item, const Duration(days: 1));
      case _Reschedule.plusWeek:
        await controller.snooze(item, const Duration(days: 7));
      case _Reschedule.pickDate:
        await pickDateAndReschedule(context, ref, item);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final label = dateControlLabel(item.dueDate, item.dueGranularity, now: now);
    // The button needs its own context to anchor the menu.
    return Builder(
      builder: (anchor) => ActionControlButton(
        label: label,
        icon: VesperIcons.dueDate,
        semanticLabel: 'Change the date of ${item.title}. Now: $label',
        onPressed: () => _open(anchor, ref),
      ),
    );
  }
}

/// `Undo`, offered for the five seconds after a change. It takes itself away when the time
/// is up, without a timer: an animation counts the remaining time down.
class UndoControl extends ConsumerStatefulWidget {
  const UndoControl({required this.row, super.key});

  final ActionRow row;

  @override
  ConsumerState<UndoControl> createState() => _UndoControlState();
}

class _UndoControlState extends ConsumerState<UndoControl> with SingleTickerProviderStateMixin {
  late final AnimationController _countdown;

  @override
  void initState() {
    super.initState();
    final left = widget.row.offer?.until.difference(clock.now()) ?? Duration.zero;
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
    if (!widget.row.canUndo(clock.now())) return const SizedBox.shrink();
    final item = widget.row.item;
    return ActionControlButton(
      label: 'Undo',
      semanticLabel: 'Undo for ${item.title}',
      onPressed: () => ref.read(actionItemsControllerProvider.notifier).undo(item.id),
    );
  }
}

/// The controls of one item: `Mark done`, the date control and `Dismiss`, or `Undo` while a
/// change can still be taken back.
class ActionItemControls extends ConsumerWidget {
  const ActionItemControls({required this.row, super.key});

  final ActionRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(actionItemsControllerProvider.notifier);
    final item = row.item;
    if (!row.isOpen) return UndoControl(row: row);
    return Wrap(
      spacing: VesperMetrics.s2,
      runSpacing: VesperMetrics.s2,
      children: [
        ActionControlButton(
          label: 'Mark done',
          semanticLabel: 'Mark done: ${item.title}',
          onPressed: () => controller.markDone(item),
        ),
        DueDateControl(item: item),
        ActionControlButton(
          label: 'Dismiss',
          semanticLabel: 'Dismiss: ${item.title}',
          onPressed: () => controller.dismiss(item),
        ),
      ],
    );
  }
}

/// The drawer's "To do": up to two items with their controls, then `+N more`.
class ActionItemsSection extends ConsumerStatefulWidget {
  const ActionItemsSection({required this.cardId, super.key});

  final String cardId;

  static const shownAtFirst = 2;

  @override
  ConsumerState<ActionItemsSection> createState() => _ActionItemsSectionState();
}

class _ActionItemsSectionState extends ConsumerState<ActionItemsSection> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider);
    final rows = [
      for (final row in ref.watch(cardActionRowsProvider(widget.cardId)))
        if (row.visibleAt(now)) row,
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final shown = _all ? rows : rows.take(ActionItemsSection.shownAtFirst).toList();
    final more = rows.length - shown.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InspectionHeading('To do'),
          for (final row in shown) ...[
            _ItemTile(row: row, now: now, type: type),
            const SizedBox(height: VesperMetrics.s4),
          ],
          if (more > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: ActionControlButton(
                label: '+$more more',
                semanticLabel: 'Show $more more to-dos',
                onPressed: () => setState(() => _all = true),
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.row, required this.now, required this.type});

  final ActionRow row;
  final DateTime now;
  final VesperTypography type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = row.item;
    final struckThrough = !row.isOpen;
    final base = type.bodyLarge.copyWith(fontSize: 15);
    final status = row.isDone
        ? 'Done'
        : row.isDismissed
        ? 'Dismissed'
        : dueSentence(item.dueDate, item.dueGranularity, now: now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A picture of the state: the named buttons below are the accessible way to change it.
            ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final controller = ref.read(actionItemsControllerProvider.notifier);
                  if (row.isOpen) {
                    unawaited(controller.markDone(item));
                  } else if (row.isDone) {
                    unawaited(controller.reopen(item));
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 2, right: VesperMetrics.s2, bottom: 2),
                  child: TaskCheck(done: row.isDone, size: 18),
                ),
              ),
            ),
            Expanded(
              child: StrikeText(item.title, style: base, struck: struckThrough),
            ),
          ],
        ),
        const SizedBox(height: VesperMetrics.s1),
        Text(status, style: type.caption),
        GoalStepsPanel(item: item),
        if (row.isOpen || row.canUndo(now)) ...[
          const SizedBox(height: VesperMetrics.s2),
          ActionItemControls(row: row),
        ],
      ],
    );
  }
}

/// The strip under a card's preview. At rest it is the one quiet line about the card's open
/// task or its expiry; while the card is hovered or has keyboard focus it becomes the
/// controls for its first open task, with `+N more` when there are others. It keeps a fixed
/// height so the stream never shifts when it appears.
class CardActionSlot extends ConsumerWidget {
  const CardActionSlot({
    required this.cardId,
    required this.showControls,
    required this.prominence,
    super.key,
  });

  final String cardId;
  final bool showControls;
  final double prominence;

  static const double height = 28;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final rows = ref.watch(cardActionRowsProvider(cardId));
    final note = ref.watch(cardNoteProvider(cardId));
    final open = rows.where((r) => r.isOpen).toList();
    final undoable = open.isEmpty ? rows.firstWhereOrNull((r) => r.canUndo(now)) : null;
    final first = open.firstOrNull ?? undoable;
    final expiresAt = ref.watch(cardViewModelProvider(cardId).select((vm) => vm?.expiresAt));
    if (note == null && first == null) return const SizedBox.shrink();

    final type = VesperTypography.of(context);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    final String kind;
    final Widget child;
    if (showControls && (first != null || expiresAt != null)) {
      kind = 'controls';
      child = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (first == null)
              // Nothing to do on this card, but it will dissolve: its expiry is the control.
              ExpiryControl(cardId: cardId)
            else if (first.isOpen) ...[
              ActionItemControls(row: first),
              if (open.length > 1) ...[
                const SizedBox(width: VesperMetrics.s3),
                Text('+${open.length - 1} more', style: type.caption),
              ],
              if (expiresAt != null) ...[
                const SizedBox(width: VesperMetrics.s3),
                ExpiryControl(cardId: cardId),
              ],
            ] else ...[
              const TaskCheck(done: true, size: 14, animateOnMount: true),
              const SizedBox(width: VesperMetrics.s2),
              StrikeText(first.item.title, style: type.caption, struck: true, animateOnMount: true),
              const SizedBox(width: VesperMetrics.s3),
              UndoControl(row: first),
            ],
          ],
        ),
      );
    } else if (note != null) {
      kind = 'note';
      // An expiring card with no open task: the quiet line is its live countdown.
      child = open.isEmpty && expiresAt != null
          ? ExpiryNote(expiresAt: expiresAt, prominence: prominence)
          : Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: mistedStyle(type.caption, TextRole.secondary, prominence),
            );
    } else {
      kind = 'empty';
      child = const SizedBox.shrink();
    }
    return SizedBox(
      height: height,
      child: AnimatedSwitcher(
        duration: reduced ? Duration.zero : VesperMetrics.micro,
        layoutBuilder: (current, previous) =>
            Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
        child: Align(alignment: Alignment.centerLeft, key: ValueKey(kind), child: child),
      ),
    );
  }
}
