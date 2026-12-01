import '../model/action_item.dart';
import 'calendar_days.dart';
import 'task_reducer.dart';

/// The Living To-Do stream's groups at one instant (spec 05, Requirement 3).
///
/// - [today]: open or snoozed items due today or earlier (overdue);
/// - [upcoming]: open or snoozed items due on a later day;
/// - [someday]: open or snoozed items with no due date;
/// - [doneToday]: items completed today, newest first, for the "Done today" footer.
///
/// Dismissed items appear nowhere. Days are local calendar dates, so the groups roll over at
/// local midnight when [of] is called with the new `now`.
final class TodoGroups {
  const TodoGroups({
    this.today = const [],
    this.upcoming = const [],
    this.someday = const [],
    this.doneToday = const [],
  });

  final List<ActionItem> today;
  final List<ActionItem> upcoming;
  final List<ActionItem> someday;
  final List<ActionItem> doneToday;

  bool get isEmpty => today.isEmpty && upcoming.isEmpty && someday.isEmpty && doneToday.isEmpty;

  /// Open items across the three groups.
  int get openCount => today.length + upcoming.length + someday.length;

  static TodoGroups of(Iterable<ActionItem> items, {required DateTime now}) {
    final todayStart = CalendarDays.dayOf(now);
    final today = <ActionItem>[];
    final upcoming = <ActionItem>[];
    final someday = <ActionItem>[];
    final done = <ActionItem>[];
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
    );
  }

  static int _byCreated(ActionItem a, ActionItem b) {
    final c = a.createdAt.compareTo(b.createdAt);
    return c != 0 ? c : a.id.compareTo(b.id);
  }
}
