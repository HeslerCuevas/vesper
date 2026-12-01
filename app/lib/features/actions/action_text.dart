import 'package:vesper_core/vesper_core.dart';

import '../stream/quiet_timestamp.dart';

/// The words for when something is due, in plain prose: "today", "tomorrow", "Friday",
/// "Nov 24", "overdue". A timed due date adds its time ("today at 8:00 PM"). No separators,
/// no stamps (design system, copy).
String dueWords(DateTime due, DueGranularity? granularity, {required DateTime now}) {
  final local = due.toLocal();
  final today = now.toLocal();
  final days = calendarDaysBetween(today, local);
  final timed = granularity == DueGranularity.time;
  final overdue = timed ? due.isBefore(now) : days < 0;
  if (overdue) return 'overdue';
  final at = timed ? ' at ${clockTime(local)}' : '';
  if (days == 0) return 'today$at';
  if (days == 1) return 'tomorrow$at';
  if (days < 7) return '${weekdayName(local)}$at';
  return '${monthDay(local, now: now)}$at';
}

/// "Due tomorrow", "Overdue", or "No date yet": the drawer's line under an item.
String dueSentence(DateTime? due, DueGranularity? granularity, {required DateTime now}) {
  if (due == null) return 'No date yet';
  final words = dueWords(due, granularity, now: now);
  return words == 'overdue' ? 'Overdue' : 'Due $words';
}

/// The date control's label: "Tomorrow", "Friday", "Overdue", or "Set date".
String dateControlLabel(DateTime? due, DueGranularity? granularity, {required DateTime now}) {
  if (due == null) return 'Set date';
  final words = dueWords(due, granularity, now: now);
  // The time of day belongs in the drawer's sentence, not on a small control.
  final short = words.split(' at ').first;
  return switch (short) {
    'today' => 'Today',
    'tomorrow' => 'Tomorrow',
    'overdue' => 'Overdue',
    // A weekday or a date is already written with its capital.
    _ => short,
  };
}

/// What the `Undo` bar says after [command] changed an item to [after]: "Marked done",
/// "Dismissed", "Moved to Friday". Plain prose, no separators.
String undoMessage(ActionCommand command, ActionItem after, {required DateTime now}) {
  switch (command) {
    case Complete():
      return 'Marked done';
    case Dismiss():
      return 'Dismissed';
    case Reopen():
      return 'Reopened';
    case Snooze() || Reschedule():
      final due = after.dueDate;
      if (due == null) return 'Date cleared';
      final words = dueWords(due, after.dueGranularity, now: now);
      return words == 'overdue' ? 'Moved, still overdue' : 'Moved to $words';
    case AddMicroSteps(:final steps):
      return '${steps.length} steps added';
    case ScheduleMicroStep(:final slot):
      return slot == null ? 'Step taken off the calendar' : 'Step rescheduled';
    case CompleteMicroStep():
      return 'Step done';
    case UncompleteMicroStep():
      return 'Step reopened';
  }
}

/// "Expires in 3 hours", "Expires in 2 days", "Expired".
String expiryPhrase(DateTime expiresAt, {required DateTime now}) {
  final left = expiresAt.difference(now);
  if (left <= Duration.zero) return 'Expired';
  if (left < const Duration(hours: 1)) {
    final minutes = left.inMinutes < 1 ? 1 : left.inMinutes;
    return 'Expires in $minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  }
  if (left < const Duration(days: 1)) {
    return 'Expires in ${left.inHours} ${left.inHours == 1 ? 'hour' : 'hours'}';
  }
  return 'Expires in ${left.inDays} ${left.inDays == 1 ? 'day' : 'days'}';
}

/// The one quiet line a resting card may carry about an open task or an expiry (spec 03,
/// Requirement 1.1): the soonest open task and its date, with how many more there are, else
/// the expiry. Null when there is nothing to say.
String? cardInlineNote({
  required List<ActionItem> open,
  required DateTime? expiresAt,
  required DateTime now,
}) {
  if (open.isNotEmpty) {
    final first = open.first;
    final due = first.dueDate;
    var line = first.title;
    if (due != null) {
      final words = dueWords(due, first.dueGranularity, now: now);
      line = words == 'overdue' ? '$line, overdue' : '$line, due $words';
    }
    if (open.length > 1) line = '$line, and ${open.length - 1} more';
    return line;
  }
  return expiresAt == null ? null : expiryPhrase(expiresAt, now: now);
}
