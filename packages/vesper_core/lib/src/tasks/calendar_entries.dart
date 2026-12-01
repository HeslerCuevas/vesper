import '../model/action_item.dart';
import 'calendar_days.dart';
import 'task_reducer.dart';

/// How a calendar entry is marked (spec 05, Requirement 2.3). Urgency is carried by one
/// terracotta mark and nothing else.
enum CalendarMark {
  /// Overdue, or due within 24 hours: the terracotta dot.
  urgent,

  /// Due later: the warm-stone dot.
  upcoming,

  /// A scheduled micro-step: a hollow warm-stone ring.
  microStep,
}

/// One thing on the calendar: a due item, or a scheduled micro-step of a goal.
final class CalendarEntry {
  const CalendarEntry({required this.item, required this.at, required this.mark, this.step});

  /// The item that is due, or the goal that owns [step].
  final ActionItem item;

  /// When it is due, or the step's slot.
  final DateTime at;
  final CalendarMark mark;

  /// Set for a micro-step entry.
  final MicroStep? step;

  bool get isStep => step != null;

  /// Stable across rebuilds: the item id, plus the step id for a micro-step.
  String get key => step == null ? item.id : '${item.id}/${step!.id}';

  /// A day-level due date has no time of day to show.
  bool get hasTime => isStep || item.dueGranularity == DueGranularity.time;
}

/// Every open or snoozed item with a due date, and every scheduled micro-step of one, placed
/// on the local day it falls on (spec 05, Requirement 2.1).
abstract final class CalendarIndex {
  /// An item due within this long, or already overdue, is urgent.
  static const Duration urgentWithin = Duration(hours: 24);

  static CalendarMark markFor(DateTime due, {required DateTime now}) =>
      due.isAfter(now.add(urgentWithin)) ? CalendarMark.upcoming : CalendarMark.urgent;

  /// Entries by local day (the key is `CalendarDays.dayOf`), each day's list in time order.
  static Map<DateTime, List<CalendarEntry>> byDay(
    Iterable<ActionItem> items, {
    required DateTime now,
  }) {
    final days = <DateTime, List<CalendarEntry>>{};
    void add(CalendarEntry entry) =>
        (days[CalendarDays.dayOf(entry.at)] ??= <CalendarEntry>[]).add(entry);

    for (final item in items) {
      if (!item.isPending) continue;
      final due = item.dueDate;
      if (due != null) {
        add(
          CalendarEntry(
            item: item,
            at: due,
            mark: markFor(due, now: now),
          ),
        );
      }
      for (final step in item.microSteps) {
        final slot = step.scheduledSlot;
        if (slot != null && !step.completed) {
          add(CalendarEntry(item: item, at: slot, mark: CalendarMark.microStep, step: step));
        }
      }
    }
    for (final list in days.values) {
      list.sort((a, b) {
        final c = a.at.compareTo(b.at);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    }
    return days;
  }

  /// The most urgent first: urgent entries, then upcoming, then micro-steps, each in time order.
  static List<CalendarEntry> byImportance(List<CalendarEntry> day) {
    int rank(CalendarEntry e) => e.mark.index;
    return [...day]..sort((a, b) {
      final c = rank(a).compareTo(rank(b));
      return c != 0 ? c : a.at.compareTo(b.at);
    });
  }
}
