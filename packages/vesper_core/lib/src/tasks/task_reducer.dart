import '../actions/reschedule.dart';
import '../model/action_item.dart';
import 'action_command.dart';

/// How many applied command ids an item remembers. Older ones are forgotten first.
///
/// 64 is far more than the commands one person can send to one item within the time a
/// retry or a double tap can happen, and it keeps the stored row small.
const int appliedCommandLimit = 64;

/// What an [ActionItem] is at [now], as a person reads it.
extension ActionItemState on ActionItem {
  /// `open` or `snoozed`: the item is still a task. Done and dismissed items are not.
  bool get isPending => status == ActionStatus.open || status == ActionStatus.snoozed;

  /// The status at [now]. A snoozed item reads as open again once its new due time has
  /// come, with no timer to flip it (spec 05, Requirement 1.4).
  ActionStatus statusAt(DateTime now) {
    if (status != ActionStatus.snoozed) return status;
    final until = snoozedUntil;
    return until == null || !now.isBefore(until) ? ActionStatus.open : ActionStatus.snoozed;
  }
}

/// Whether [after] differs from [before] in anything but the remembered command ids. A
/// command that did not apply changes only those, and must not count as an interaction with
/// the source card (spec 05, Requirement 1.6).
bool changesActionState(ActionItem before, ActionItem after) =>
    after.copyWith(appliedCommandIds: before.appliedCommandIds) != before;

/// The one function that changes an [ActionItem] (spec 05, Requirement 1.1). Pure and total.
///
/// - **Idempotent.** A command whose `commandId` is already in `appliedCommandIds` returns
///   [item] unchanged. A command that does not apply to the item's state (a snooze of a
///   dismissed item) changes nothing but is still remembered, so it never takes effect later
///   when the item has moved on.
/// - **Snooze** moves the due date to `max(dueDate ?? now, now) + by` and sets the status
///   `snoozed` until then.
/// - **Reschedule** sets the due date and the status `open`.
/// - **Complete** and **Reopen** set `completedAt` or clear it; **Dismiss** hides the item.
/// - Every change that takes effect sets `updatedAt` to [now].
ActionItem reduce(ActionItem item, ActionCommand command, DateTime now) {
  if (command.itemId != item.id) return item;
  if (item.appliedCommandIds.contains(command.commandId)) return item;
  final at = now.toUtc();
  final next = _apply(item, command, at) ?? item;
  return next.copyWith(appliedCommandIds: _remember(item.appliedCommandIds, command.commandId));
}

/// [ids] with [id] added, keeping the newest [appliedCommandLimit].
List<String> _remember(List<String> ids, String id) {
  final all = [...ids, id];
  return all.length <= appliedCommandLimit ? all : all.sublist(all.length - appliedCommandLimit);
}

/// The item after [command], or null when the command does not apply to it.
ActionItem? _apply(ActionItem item, ActionCommand command, DateTime at) {
  switch (command) {
    case Complete():
      if (!item.isPending) return null;
      return item.copyWith(
        status: ActionStatus.completed,
        completedAt: at,
        snoozedUntil: null,
        updatedAt: at,
      );
    case Dismiss():
      if (!item.isPending) return null;
      return item.copyWith(status: ActionStatus.dismissed, snoozedUntil: null, updatedAt: at);
    case Reopen():
      if (item.isPending) return null;
      return item.copyWith(
        status: ActionStatus.open,
        completedAt: null,
        snoozedUntil: null,
        updatedAt: at,
      );
    case Snooze(:final by):
      if (!item.isPending || by <= Duration.zero) return null;
      final moved = snoozedDue(item.dueDate, item.dueGranularity, by, now: at);
      return item.copyWith(
        status: ActionStatus.snoozed,
        dueDate: moved.instant,
        dueGranularity: moved.granularity,
        snoozedUntil: moved.instant,
        updatedAt: at,
      );
    case Reschedule(:final to, :final granularity):
      if (!item.isPending) return null;
      return item.copyWith(
        status: ActionStatus.open,
        dueDate: to?.toUtc(),
        dueGranularity: to == null
            ? null
            : granularity ?? item.dueGranularity ?? DueGranularity.day,
        snoozedUntil: null,
        updatedAt: at,
      );
    case AddMicroSteps(:final steps):
      if (!item.isPending || item.microSteps.isNotEmpty) return null;
      final ids = <String>{};
      final kept = [
        for (final s in steps)
          if (s.title.trim().isNotEmpty && ids.add(s.id)) s.copyWith(title: s.title.trim()),
      ].take(AddMicroSteps.maxSteps).toList();
      if (kept.isEmpty) return null;
      return item.copyWith(microSteps: kept, updatedAt: at);
    case ScheduleMicroStep(:final stepId, :final slot):
      return _withStep(item, stepId, at, (s) => s.copyWith(scheduledSlot: slot?.toUtc()));
    case CompleteMicroStep(:final stepId):
      return _withStep(item, stepId, at, (s) => s.copyWith(completed: true));
    case UncompleteMicroStep(:final stepId):
      return _withStep(item, stepId, at, (s) => s.copyWith(completed: false));
  }
}

ActionItem? _withStep(
  ActionItem item,
  String stepId,
  DateTime at,
  MicroStep Function(MicroStep step) change,
) {
  if (!item.isPending) return null;
  final index = item.microSteps.indexWhere((s) => s.id == stepId);
  if (index < 0) return null;
  final steps = [...item.microSteps];
  steps[index] = change(steps[index]);
  return item.copyWith(microSteps: steps, updatedAt: at);
}

/// The due date after a snooze of [by]: `max(due ?? now, now) + by`.
///
/// A whole number of days moves local calendar days and keeps a timed item's time of day,
/// or the start of the day for a day-level one. Any other length is added as exact time and
/// makes the due date timed. The result is always strictly later than [due] and [now].
Due snoozedDue(DateTime? due, DueGranularity? granularity, Duration by, {required DateTime now}) {
  final wholeDays = by.inMicroseconds % Duration.microsecondsPerDay == 0;
  if (wholeDays) return ActionDates.plusDays(due, granularity, by.inDays, now: now);
  final base = (due == null || due.isBefore(now)) ? now : due;
  return (instant: base.add(by).toUtc(), granularity: DueGranularity.time);
}
