/// Calendar arithmetic on local dates, for the Grimoire's grids.
///
/// A "day" here is the local date as a `DateTime` at the start of that day. Every step goes
/// through `DateTime(year, month, day + n)`, never `add(Duration(days: n))`, so a
/// daylight-saving change cannot skip or repeat a day.
abstract final class CalendarDays {
  /// The local start-of-day of [instant].
  static DateTime dayOf(DateTime instant) {
    final local = instant.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// [day] moved [days] calendar days (negative goes back).
  static DateTime addDays(DateTime day, int days) => DateTime(day.year, day.month, day.day + days);

  /// The first day of [day]'s month.
  static DateTime monthOf(DateTime day) => DateTime(day.year, day.month);

  /// [month] moved [months] months (negative goes back), as the first of that month.
  static DateTime addMonths(DateTime month, int months) =>
      DateTime(month.year, month.month + months);

  /// Whether two days are the same calendar date.
  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// The first day of the week that holds [day], where weeks start on [firstWeekday]
  /// (`DateTime.monday` to `DateTime.sunday`).
  static DateTime weekStart(DateTime day, {required int firstWeekday}) {
    final back = (day.weekday - firstWeekday + 7) % 7;
    return addDays(DateTime(day.year, day.month, day.day), -back);
  }

  /// The seven days of the week that holds [day].
  static List<DateTime> weekOf(DateTime day, {required int firstWeekday}) {
    final start = weekStart(day, firstWeekday: firstWeekday);
    return [for (var i = 0; i < 7; i++) addDays(start, i)];
  }

  /// The 42 days (6 rows of 7) that fill a month grid for [month]: the weeks that hold its
  /// first day, padded with the neighbouring months.
  static List<DateTime> monthGrid(DateTime month, {required int firstWeekday}) {
    final start = weekStart(DateTime(month.year, month.month), firstWeekday: firstWeekday);
    return [for (var i = 0; i < 42; i++) addDays(start, i)];
  }
}
