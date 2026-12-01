@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/arbitraries.dart';
import '../support/pbt.dart';

/// PBT P8 (spec 05 task 3.1, Requirement 5.3): where micro-steps go.
///
/// For random busy calendars, start instants (including daylight-saving changes and a leap
/// day), working hours and spreads, every placed slot lies inside the working hours, is ten
/// minutes long, starts on the half hour at or after the start instant, overlaps neither
/// the busy intervals nor another slot, and the slots are strictly increasing. The count is
/// honored whenever the 14-day horizon leaves room, and the choice is the earliest free one.
void main() {
  configurePbt();

  /// A busy interval from 2 hours before to 15 days after [from], up to 4 hours long (zero
  /// length included).
  TimeInterval busyAt(DateTime from, int startMinutes, int lengthMinutes) {
    final start = from.add(Duration(minutes: startMinutes));
    return TimeInterval(start, start.add(Duration(minutes: lengthMinutes)));
  }

  final busyArb = list(
    combine2(integer(min: -120, max: 15 * 24 * 60), integer(min: 0, max: 240)),
    maxLength: 40,
  );

  /// (startHour, endHour): the default most of the time, else any window of 1 to 24 hours.
  final hoursArb =
      combine3(integer(min: 0, max: 3), integer(min: 0, max: 22), integer(min: 1, max: 24)).map((
        p,
      ) {
        if (p.$1 != 0) return WorkingHours.standard;
        final start = p.$2;
        final end = start + 1 + (p.$3 - 1) % (24 - start);
        return WorkingHours(startHour: start, endHour: end);
      });

  final inputArb = combine5(instantArb(), busyArb, hoursArb, integer(min: 0, max: 8), boolean());

  List<Slot> run(DateTime from, List<(int, int)> raw, WorkingHours hours, int count, bool daily) =>
      SlotFinder.placeSteps(
        count: count,
        from: from,
        busy: [for (final (s, l) in raw) busyAt(from, s, l)],
        hours: hours,
        spread: daily ? Spread.oneDaily : Spread.allToday,
      );

  property('property P8: slots are 10 minutes, in working hours, free and increasing', () {
    forAll(inputArb, (p) {
      final (from, raw, hours, count, daily) = p;
      final busy = [for (final (s, l) in raw) busyAt(from, s, l)];
      final slots = run(from, raw, hours, count, daily);

      expect(slots.length, lessThanOrEqualTo(count));
      final firstDay = CalendarDays.dayOf(SlotFinder.ceilToHalfHour(from));
      final horizonEnd = CalendarDays.addDays(firstDay, SlotFinder.horizonDays);

      for (final slot in slots) {
        expect(slot.end.difference(slot.start), const Duration(minutes: 10));
        final local = slot.start.toLocal();
        expect(local.minute % 30, 0, reason: 'on the half hour');
        expect(local.second + local.millisecond + local.microsecond, 0);
        final minuteOfDay = local.hour * 60 + local.minute;
        expect(minuteOfDay, greaterThanOrEqualTo(hours.startHour * 60), reason: 'after opening');
        expect(minuteOfDay + 10, lessThanOrEqualTo(hours.endHour * 60), reason: 'done by closing');
        expect(slot.start.isBefore(from), isFalse, reason: 'not in the past');
        expect(slot.start.difference(from), lessThan(Duration(days: SlotFinder.horizonDays + 1)));
        expect(CalendarDays.dayOf(slot.start).isBefore(horizonEnd), isTrue, reason: 'horizon');
        for (final b in busy) {
          expect(slot.overlaps(b), isFalse, reason: '$slot overlaps busy $b');
        }
      }
      for (var i = 1; i < slots.length; i++) {
        expect(slots[i].start.isAfter(slots[i - 1].start), isTrue, reason: 'strictly increasing');
        expect(slots[i].overlaps(slots[i - 1]), isFalse);
      }
      if (daily) {
        final days = slots.map((s) => CalendarDays.dayOf(s.start)).toList();
        expect(days.toSet().length, days.length, reason: 'one step a day');
      }
    });
  });

  property('property P8: the count is honored when nothing is in the way', () {
    forAll(combine4(instantArb(), hoursArb, integer(min: 0, max: 7), boolean()), (p) {
      final (from, hours, count, daily) = p;
      final slots = run(from, const [], hours, count, daily);
      expect(slots.length, count, reason: '14 days hold at least 7 slots in any window');
    });
  });

  property('property P8: each step takes the earliest free slot, so none is wasted', () {
    forAll(inputArb, (p) {
      final (from, raw, hours, count, daily) = p;
      final busy = [for (final (s, l) in raw) busyAt(from, s, l)];
      final slots = run(from, raw, hours, count, daily);

      // An independent walk over every half hour of the horizon.
      final expected = <Slot>[];
      final earliest = SlotFinder.ceilToHalfHour(from);
      final firstDay = CalendarDays.dayOf(earliest);
      for (var d = 0; d < SlotFinder.horizonDays && expected.length < count; d++) {
        final day = CalendarDays.addDays(firstDay, d);
        for (var m = 0; m < 24 * 60 && expected.length < count; m += 30) {
          if (m < hours.startHour * 60 || m + 10 > hours.endHour * 60) continue;
          final t = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
          if (t.hour * 60 + t.minute != m) continue;
          if (t.isBefore(earliest)) continue;
          final slot = TimeInterval(t, t.add(const Duration(minutes: 10)));
          if (busy.any(slot.overlaps) || expected.any(slot.overlaps)) continue;
          expected.add(slot);
          if (daily) break;
        }
      }
      expect(slots, expected);
    });
  });

  group('ceilToHalfHour', () {
    property('property: rounds up to the next :00 or :30, never down, by under 30 minutes', () {
      forAll(instantArb(), (instant) {
        final c = SlotFinder.ceilToHalfHour(instant);
        expect(c.isBefore(instant.toLocal()), isFalse);
        expect(
          c.difference(instant).inMicroseconds,
          lessThan(const Duration(minutes: 30).inMicroseconds + 1),
        );
        expect(c.minute % 30, 0);
        expect(c.second + c.millisecond + c.microsecond, 0);
      });
    });
  });
}
