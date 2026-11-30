import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  // Local times, so the tests do not depend on the machine's time zone.
  final now = DateTime(2026, 11, 29, 21, 30);

  group('plusDays', () {
    test('a day-level task moves a calendar day and stays at the start of its day', () {
      final due = DateTime(2026, 12, 3).toUtc();
      final moved = ActionDates.plusDays(due, DueGranularity.day, 1, now: now);
      expect(moved.instant.toLocal(), DateTime(2026, 12, 4));
      expect(moved.granularity, DueGranularity.day);
    });

    test('a timed task keeps its time of day', () {
      final due = DateTime(2026, 12, 3, 20).toUtc();
      final moved = ActionDates.plusDays(due, DueGranularity.time, 7, now: now);
      expect(moved.instant.toLocal(), DateTime(2026, 12, 10, 20));
      expect(moved.granularity, DueGranularity.time);
    });

    test('an overdue or undated task moves from today, not from the past', () {
      final overdue = DateTime(2026, 11, 20).toUtc();
      expect(
        ActionDates.plusDays(overdue, DueGranularity.day, 1, now: now).instant.toLocal(),
        DateTime(2026, 11, 30),
      );
      expect(
        ActionDates.plusDays(null, null, 1, now: now).instant.toLocal(),
        DateTime(2026, 11, 30),
      );
      expect(ActionDates.plusDays(null, null, 7, now: now).granularity, DueGranularity.day);
    });

    test('months, years and leap days roll over on the calendar', () {
      expect(
        ActionDates.plusDays(
          DateTime(2026, 12, 31).toUtc(),
          DueGranularity.day,
          1,
          now: now,
        ).instant.toLocal(),
        DateTime(2027, 1, 1),
      );
      expect(
        ActionDates.plusDays(
          DateTime(2028, 2, 28, 9).toUtc(),
          DueGranularity.time,
          1,
          now: DateTime(2028, 1, 1),
        ).instant.toLocal(),
        DateTime(2028, 2, 29, 9),
      );
    });

    test('it is a calendar step: one day later is always the next local date', () {
      // Across every day of a year, wherever a clock change falls.
      var day = DateTime(2026, 1, 1, 8);
      for (var i = 0; i < 366; i++) {
        final moved = ActionDates.plusDays(
          day.toUtc(),
          DueGranularity.time,
          1,
          now: DateTime(2025),
        );
        final local = moved.instant.toLocal();
        final expected = DateTime(day.year, day.month, day.day + 1, 8);
        expect(local, expected, reason: '$day');
        day = expected;
      }
    });
  });

  group('onDay', () {
    test('a day-level or missing due date becomes the start of the picked day', () {
      final picked = DateTime(2026, 12, 24, 15, 45);
      final a = ActionDates.onDay(picked, null, null);
      expect(a.instant.toLocal(), DateTime(2026, 12, 24));
      expect(a.granularity, DueGranularity.day);
      final b = ActionDates.onDay(picked, DateTime(2026, 12, 1).toUtc(), DueGranularity.day);
      expect(b.instant.toLocal(), DateTime(2026, 12, 24));
    });

    test('a timed due date keeps its time on the picked day', () {
      final moved = ActionDates.onDay(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 1, 20, 15).toUtc(),
        DueGranularity.time,
      );
      expect(moved.instant.toLocal(), DateTime(2026, 12, 24, 20, 15));
      expect(moved.granularity, DueGranularity.time);
    });
  });
}
