import 'package:meta/meta.dart';

import '../model/action_item.dart';
import '../tasks/calendar_days.dart';
import '../tasks/task_reducer.dart';

/// A stretch of time, from [start] up to but not including [end].
///
/// Two intervals overlap when each starts before the other ends, so one that ends exactly
/// where the next starts does not overlap it, and an empty interval overlaps nothing.
@immutable
final class TimeInterval {
  const TimeInterval(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool overlaps(TimeInterval other) => start.isBefore(other.end) && other.start.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is TimeInterval && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TimeInterval($start, $end)';
}

/// A slot a micro-step was given: an [TimeInterval] of [SlotFinder.stepLength].
typedef Slot = TimeInterval;

/// The window a person can be asked to start things in, as local clock hours (spec 05,
/// glossary: 09:00 to 21:00, weekends included).
@immutable
final class WorkingHours {
  const WorkingHours({this.startHour = 9, this.endHour = 21})
    : assert(startHour >= 0 && startHour < endHour && endHour <= 24);

  /// The first hour a step may start in.
  final int startHour;

  /// A step must end by this hour (exclusive of nothing past it).
  final int endHour;

  static const WorkingHours standard = WorkingHours();

  @override
  bool operator ==(Object other) =>
      other is WorkingHours && other.startHour == startHour && other.endHour == endHour;

  @override
  int get hashCode => Object.hash(startHour, endHour);
}

/// How many steps go on one day.
enum Spread {
  /// One step a day, from the first free slot, then the next day (the default).
  oneDaily,

  /// As many as fit today, one after another (`all today`); any that do not fit carry over
  /// to the following days.
  allToday,
}

/// Places a goal's micro-steps in free time (spec 05, Requirement 5.3).
abstract final class SlotFinder {
  /// Every step is exactly this long.
  static const Duration stepLength = Duration(minutes: 10);

  /// Candidates start on the half hour.
  static const Duration grid = Duration(minutes: 30);

  /// How far ahead it looks, in calendar days counting the day of `from`. Past it, the
  /// steps stay unscheduled and the screen offers "Someday".
  static const int horizonDays = 14;

  /// A timed due item holds this much of the calendar from its due time.
  static const Duration timedItemBlock = Duration(minutes: 30);

  /// [instant] (as local time) rounded up to the next half hour. A time already on the half
  /// hour stays; seconds and below always round up.
  static DateTime ceilToHalfHour(DateTime instant) {
    final local = instant.toLocal();
    // How far past the last half hour the wall clock is. Adding the rest as real time (not
    // building a new wall-clock time) is right even in the repeated hour of a clock change.
    final into =
        (local.minute % 30) * Duration.microsecondsPerMinute +
        local.second * Duration.microsecondsPerSecond +
        local.millisecond * Duration.microsecondsPerMillisecond +
        local.microsecond;
    if (into == 0) return local;
    return local.add(Duration(microseconds: grid.inMicroseconds - into));
  }

  /// Up to [count] slots of [stepLength], in strictly increasing order, each starting on the
  /// half hour at or after `ceilToHalfHour(from)` and lying wholly inside [hours] (local
  /// time), overlapping neither [busy] nor each other.
  ///
  /// With [Spread.oneDaily] each step goes on its own day; with [Spread.allToday] they follow
  /// one another from the first free slot. It gives up past [horizonDays] and then returns
  /// fewer than [count] slots (possibly none).
  static List<Slot> placeSteps({
    required int count,
    required DateTime from,
    required List<TimeInterval> busy,
    WorkingHours hours = WorkingHours.standard,
    Spread spread = Spread.oneDaily,
  }) {
    if (count <= 0) return const [];
    final earliest = ceilToHalfHour(from);
    final firstDay = CalendarDays.dayOf(earliest);
    final placed = <Slot>[];
    DateTime? last;

    for (var d = 0; d < horizonDays && placed.length < count; d++) {
      final day = CalendarDays.addDays(firstDay, d);
      // Candidates are wall-clock half hours. Building each from clock fields (not by adding
      // a Duration) keeps them on the half hour across a daylight-saving change.
      for (
        var m = hours.startHour * 60;
        placed.length < count && m + stepLength.inMinutes <= hours.endHour * 60;
        m += grid.inMinutes
      ) {
        final t = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
        // A wall-clock time that does not exist (the spring-forward hour) is moved by
        // DateTime to another time; skip it rather than place a step there.
        if (t.hour != m ~/ 60 || t.minute != m % 60) continue;
        if (t.isBefore(earliest)) continue;
        if (last != null && !t.isAfter(last)) continue;
        final slot = TimeInterval(t, t.add(stepLength));
        if (busy.any(slot.overlaps) || placed.any(slot.overlaps)) continue;
        placed.add(slot);
        last = t;
        if (spread == Spread.oneDaily) break;
      }
    }
    return placed;
  }

  /// What already holds calendar time, for [placeSteps]: the scheduled steps that are not
  /// done, and the timed due items (an all-day deadline holds nothing). Done, dismissed and
  /// [exceptItemId]'s own steps are left out, so a goal can be placed again over itself.
  static List<TimeInterval> busyFor(Iterable<ActionItem> items, {String? exceptItemId}) {
    final busy = <TimeInterval>[];
    for (final item in items) {
      if (!item.isPending) continue;
      final due = item.dueDate;
      if (due != null && item.dueGranularity == DueGranularity.time && item.id != exceptItemId) {
        busy.add(TimeInterval(due, due.add(timedItemBlock)));
      }
      if (item.id == exceptItemId) continue;
      for (final step in item.microSteps) {
        final slot = step.scheduledSlot;
        if (slot == null || step.completed) continue;
        busy.add(TimeInterval(slot, slot.add(Duration(minutes: step.estimatedMinutes))));
      }
    }
    return busy;
  }
}
