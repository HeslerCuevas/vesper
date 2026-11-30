import 'package:vesper_core/vesper_core.dart';

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// 8:12 PM for a local time.
String clockTime(DateTime local) => _clock(local);

/// The full weekday name of a local date (Monday).
String weekdayName(DateTime local) => _weekdays[local.weekday - 1];

/// Nov 24, with the year (Nov 24, 2027) when it is not [now]'s year.
String monthDay(DateTime local, {required DateTime now}) {
  final date = '${_months[local.month - 1]} ${local.day}';
  return local.year == now.toLocal().year ? date : '$date, ${local.year}';
}

String _clock(DateTime local) {
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour12:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
}

/// Whole calendar days from [from] to [to] in local time (DST safe).
int calendarDaysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// Whether two instants fall on the same local calendar day.
bool isSameLocalDay(DateTime a, DateTime b) => calendarDaysBetween(a.toLocal(), b.toLocal()) == 0;

/// The quiet timestamp of a card, in natural prose: "Today, 8:12 PM",
/// "Yesterday, 6:18 PM", "Monday, 9:06 AM", then "Nov 3, 8:12 PM" (with the year
/// when it is not this one). No separators, no stamps.
String quietTimestamp(DateTime when, {required DateTime now}) {
  final w = when.toLocal();
  final n = now.toLocal();
  final days = calendarDaysBetween(w, n);
  final time = _clock(w);
  if (days <= 0) return 'Today, $time';
  if (days == 1) return 'Yesterday, $time';
  if (days < 7) return '${_weekdays[w.weekday - 1]}, $time';
  final date = '${_months[w.month - 1]} ${w.day}';
  return w.year == n.year ? '$date, $time' : '$date, ${w.year}, $time';
}

/// "From today", "From 3 days ago", "From 2 weeks ago": the drawer's age line.
String ageCaption(DateTime when, {required DateTime now}) {
  final days = calendarDaysBetween(when.toLocal(), now.toLocal());
  if (days <= 0) return 'From today';
  if (days == 1) return 'From yesterday';
  if (days < 14) return 'From $days days ago';
  if (days < 60) return 'From ${days ~/ 7} weeks ago';
  if (days < 365) return 'From ${days ~/ 30} months ago';
  return 'From over a year ago';
}

/// The time-of-day greeting. Vesper has no accounts, so there is never a name.
String greetingFor(DateTime now) {
  final hour = now.toLocal().hour;
  if (hour >= 5 && hour < 12) return 'Good morning.';
  if (hour >= 12 && hour < 18) return 'Good afternoon.';
  if (hour >= 18 && hour < 22) return 'Good evening.';
  return 'Good night.';
}

String _weather(WeatherCondition c) => switch (c) {
  WeatherCondition.clear => 'clear',
  WeatherCondition.partlyCloudy => 'partly cloudy',
  WeatherCondition.cloudy => 'cloudy',
  WeatherCondition.fog => 'foggy',
  WeatherCondition.drizzle => 'drizzling',
  WeatherCondition.rain => 'raining',
  WeatherCondition.snow => 'snowing',
  WeatherCondition.thunderstorm => 'stormy',
};

/// The location and weather stamp as one plain sentence ("In Santo Domingo, 27 degrees
/// and raining"), or `null` when the card carries neither.
String? stampSentence(ContextStamp stamp) {
  final place = stamp.locationName?.trim();
  final temp = stamp.tempC;
  final weather = stamp.weatherCondition;
  final parts = <String>[
    if (temp != null) '${temp.round()} degrees',
    if (weather != null) _weather(weather),
  ];
  final conditions = parts.join(' and ');
  final hasPlace = place != null && place.isNotEmpty;
  if (!hasPlace && conditions.isEmpty) return null;
  if (!hasPlace) return 'It was $conditions';
  return conditions.isEmpty ? 'In $place' : 'In $place, $conditions';
}
