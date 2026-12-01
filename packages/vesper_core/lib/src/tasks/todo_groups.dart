import '../model/action_item.dart';
import 'calendar_days.dart';
import 'calendar_entries.dart';
import 'task_reducer.dart';

/// The Living To-Do stream's groups at one instant (spec 05, Requirement 3).
///
/// - [today]: open or snoozed items due today or earlier (overdue);
/// - [upcoming]: open or snoozed items due on a later day;
/// - [someday]: open or snoozed items with no due date;
/// - [doneToday]: items completed today, newest first, for the "Done today" footer.
/// - [todaySteps] and [upcomingSteps]: the scheduled micro-steps of open goals that fall on or
///   before today, and on a later day, in time order (spec 05, Requirement 5.4).
///
/// Dismissed items appear nowhere. Days are local calendar dates, so the groups roll over at
/// local midnight when [of] is called with the new `now`.
final class TodoGroups {
  const TodoGroups({
    this.today = const [],
    this.upcoming = const [],
    this.someday = const [],
    this.doneToday = const [],
    this.todaySteps = const [],
    this.upcomingSteps = const [],
  });

  final List<ActionItem> today;
  final List<ActionItem> upcoming;
  final List<ActionItem> someday;
  final List<ActionItem> doneToday;
  final List<CalendarEntry> todaySteps;
  final List<CalendarEntry> upcomingSteps;

  bool get isEmpty =>
      today.isEmpty &&
      upcoming.isEmpty &&
      someday.isEmpty &&
      doneToday.isEmpty &&
      todaySteps.isEmpty &&
      upcomingSteps.isEmpty;

  /// Open items and scheduled steps across the groups.
  int get openCount =>
      today.length + upcoming.length + someday.length + todaySteps.length + upcomingSteps.length;

  static TodoGroups of(Iterable<ActionItem> items, {required DateTime now}) {
    final todayStart = CalendarDays.dayOf(now);
    final today = <ActionItem>[];
    final upcoming = <ActionItem>[];
    final someday = <ActionItem>[];
    final done = <ActionItem>[];
    final todaySteps = <CalendarEntry>[];
    final upcomingSteps = <CalendarEntry>[];
    for (final item in items) {
      if (item.isPending) {
        final due = item.dueDate;
        if (due == null) {
          someday.add(item);
        } else if (CalendarDays.dayOf(due).isAfter(todayStart)) {
          upcoming.add(item);
        } else {
          today.add(item);
        }
        for (final step in item.microSteps) {
          final slot = step.scheduledSlot;
          if (slot == null || step.completed) continue;
          final entry = CalendarEntry(
            item: item,
            at: slot,
            mark: CalendarMark.microStep,
            step: step,
          );
          (CalendarDays.dayOf(slot).isAfter(todayStart) ? upcomingSteps : todaySteps).add(entry);
        }
      } else if (item.status == ActionStatus.completed) {
        final at = item.completedAt;
        if (at != null && CalendarDays.sameDay(CalendarDays.dayOf(at), todayStart)) {
          done.add(item);
        }
      }
    }
    int byDue(ActionItem a, ActionItem b) {
      final c = a.dueDate!.compareTo(b.dueDate!);
      return c != 0 ? c : _byCreated(a, b);
    }

    return TodoGroups(
      today: today..sort(byDue),
      upcoming: upcoming..sort(byDue),
      someday: someday..sort(_byCreated),
      doneToday: done..sort((a, b) => b.completedAt!.compareTo(a.completedAt!)),
      todaySteps: todaySteps..sort(_bySlot),
      upcomingSteps: upcomingSteps..sort(_bySlot),
    );
  }

  static int _bySlot(CalendarEntry a, CalendarEntry b) {
    final c = a.at.compareTo(b.at);
    return c != 0 ? c : a.key.compareTo(b.key);
  }

  static int _byCreated(ActionItem a, ActionItem b) {
    final c = a.createdAt.compareTo(b.createdAt);
    return c != 0 ? c : a.id.compareTo(b.id);
  }
}
