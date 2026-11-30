import '../model/action_item.dart';

/// A due date after a reschedule: the instant (UTC) and how exact it is.
typedef Due = ({DateTime instant, DueGranularity granularity});

/// The date arithmetic behind the compact reschedule picker (`+1 day`, `+1 week`, "Pick
/// date"; spec 03, Requirement 3.3).
///
/// Every step is made on local calendar dates, never by adding multiples of 24 hours, so a
/// daylight-saving change cannot move a task to the wrong day. A day-level due date stays at
/// the start of its local day; a timed one keeps its time of day. The same convention as the
/// `TemporalResolver`'s output.
abstract final class ActionDates {
  /// [item]'s due date moved [days] calendar days later.
  ///
  /// The step starts from the current due date, or from [now] when there is none or it is
  /// already past, so "+1 day" on an overdue task means tomorrow, not "still yesterday".
  static Due plusDays(
    DateTime? due,
    DueGranularity? granularity,
    int days, {
    required DateTime now,
  }) {
    final kind = granularity ?? DueGranularity.day;
    final base = (due == null || due.isBefore(now)) ? now : due;
    final local = base.toLocal();
    final moved = kind == DueGranularity.time
        ? DateTime(local.year, local.month, local.day + days, local.hour, local.minute)
        : DateTime(local.year, local.month, local.day + days);
    return (instant: moved.toUtc(), granularity: kind);
  }

  /// The task moved to the calendar day of [picked]. A timed due date keeps its time of day;
  /// a day-level or missing one becomes the start of that day.
  static Due onDay(DateTime picked, DateTime? due, DueGranularity? granularity) {
    final day = picked.toLocal();
    if (due != null && granularity == DueGranularity.time) {
      final time = due.toLocal();
      return (
        instant: DateTime(day.year, day.month, day.day, time.hour, time.minute).toUtc(),
        granularity: DueGranularity.time,
      );
    }
    return (
      instant: DateTime(day.year, day.month, day.day).toUtc(),
      granularity: DueGranularity.day,
    );
  }
}
