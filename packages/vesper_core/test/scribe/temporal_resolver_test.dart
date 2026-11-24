import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  // Tuesday 2026-11-24, 16:10 at UTC-04:00 (20:10 UTC).
  final captured = DateTime.utc(2026, 11, 24, 20, 10);
  const offset = Duration(hours: -4);

  ResolvedTime? one(String text, {DateTime? at, Duration off = offset}) =>
      TemporalResolver.first(text, capturedAt: at ?? captured, utcOffset: off);

  /// The local wall clock of a resolved time as `yyyy-MM-dd HH:mm`.
  String? local(String text, {DateTime? at, Duration off = offset}) {
    final r = one(text, at: at, off: off);
    if (r == null) return null;
    final w = r.wallClock(off);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${w.year}-${two(w.month)}-${two(w.day)} ${two(w.hour)}:${two(w.minute)}';
  }

  group('relative days', () {
    final cases = <String, String>{
      'today': '2026-11-24 00:00',
      'tomorrow': '2026-11-25 00:00',
      'Tmrw': '2026-11-25 00:00',
      'the day after tomorrow': '2026-11-26 00:00',
      'tonight': '2026-11-24 20:00',
    };
    cases.forEach((input, expected) {
      test(input, () => expect(local(input), expected));
    });

    test('day phrases are day granularity, tonight is time granularity', () {
      expect(one('tomorrow')!.granularity, DueGranularity.day);
      expect(one('tonight')!.granularity, DueGranularity.time);
    });

    test('a day instant is local midnight, converted to UTC', () {
      expect(one('tomorrow')!.instant, DateTime.utc(2026, 11, 25, 4));
    });
  });

  group('weekdays (captured on a Tuesday)', () {
    final cases = <String, String>{
      'Wednesday': '2026-11-25 00:00',
      'on Friday': '2026-11-27 00:00',
      'Tuesday': '2026-12-01 00:00', // a bare weekday is never today
      'this Tuesday': '2026-11-24 00:00',
      'this Friday': '2026-11-27 00:00',
      'next Monday': '2026-11-30 00:00',
      'next Tuesday': '2026-12-01 00:00',
      'next Friday': '2026-12-04 00:00',
      'next Sunday': '2026-12-06 00:00',
      'fri': '2026-11-27 00:00',
      'THURS': '2026-11-26 00:00',
    };
    cases.forEach((input, expected) {
      test(input, () => expect(local(input), expected));
    });

    test('next Monday captured on a Sunday is tomorrow', () {
      final sunday = DateTime.utc(2026, 11, 29, 15);
      expect(local('next Monday', at: sunday), '2026-11-30 00:00');
    });
  });

  group('absolute dates', () {
    final cases = <String, String>{
      'Dec 4': '2026-12-04 00:00',
      'December 4th': '2026-12-04 00:00',
      'dec. 4': '2026-12-04 00:00',
      '4 Dec': '2026-12-04 00:00',
      '4th of December': '2026-12-04 00:00',
      '12/04': '2026-12-04 00:00',
      '12/4/2027': '2027-12-04 00:00',
      '12/04/27': '2027-12-04 00:00',
      '25/12': '2026-12-25 00:00', // day first only when the first number cannot be a month
      '2027-01-09': '2027-01-09 00:00',
      'Dec 4, 2028': '2028-12-04 00:00',
      'Nov 24': '2026-11-24 00:00', // today counts
      'Nov 23': '2027-11-23 00:00', // already passed: next year
      'Jan 1': '2027-01-01 00:00',
      'Feb 29': '2028-02-29 00:00', // waits for the next leap year
      'may 5': '2027-05-05 00:00',
      '27 May': '2027-05-27 00:00',
    };
    cases.forEach((input, expected) {
      test(input, () => expect(local(input), expected));
    });

    test('explicit past dates stay in the past, as written', () {
      expect(local('12/04/2020'), '2020-12-04 00:00');
    });

    for (final bad in [
      'Feb 30',
      '13/45',
      '1/2 cup of flour',
      '2 may be late',
      'Dec 4 1500 words',
      '2026-13-01',
      'version 1/2/3',
      '',
      'nothing here',
    ]) {
      test('no date in "$bad"', () {
        final r = one(bad);
        // "Dec 4 1500 words" still has the date Dec 4, without a year.
        if (bad.startsWith('Dec 4 1500')) {
          expect(local(bad), '2026-12-04 00:00');
        } else {
          expect(r, isNull);
        }
      });
    }
  });

  group('times', () {
    final cases = <String, String>{
      'at 8pm': '2026-11-24 20:00', // still ahead today
      '8:30 p.m.': '2026-11-24 20:30',
      'at 8am': '2026-11-25 08:00', // already passed today
      '12am': '2026-11-25 00:00',
      '12pm': '2026-11-25 12:00',
      '4:11pm': '2026-11-24 16:11',
      '4:10pm': '2026-11-25 16:10', // same minute is not "ahead"
      'at 20:15': '2026-11-24 20:15',
      'noon': '2026-11-25 12:00',
      'midnight': '2026-11-25 00:00',
    };
    cases.forEach((input, expected) {
      test(input, () => expect(local(input), expected));
    });

    for (final bad in ['at 8', '13pm', '0am', '7:75pm', 'the 8 pmx']) {
      test('"$bad" is not a time', () => expect(one(bad), isNull));
    }
  });

  group('date and time together', () {
    final cases = <String, String>{
      'tomorrow at 8pm': '2026-11-25 20:00',
      'tomorrow 8am': '2026-11-25 08:00',
      'Friday at 5:30pm': '2026-11-27 17:30',
      'Dec 4, 8pm': '2026-12-04 20:00',
      '8pm tomorrow': '2026-11-25 20:00',
      'at 9am on Friday': '2026-11-27 09:00',
      '12/04 @ 18:45': '2026-12-04 18:45',
      'next Tuesday at noon': '2026-12-01 12:00',
      'in 2 days at 7am': '2026-11-26 07:00',
    };
    cases.forEach((input, expected) {
      test(input, () {
        expect(local(input), expected);
        expect(one(input)!.granularity, DueGranularity.time);
      });
    });

    test('the source span covers the whole phrase', () {
      const text = 'Call mom tomorrow at 8pm please';
      final r = one(text)!;
      expect(r.sourceSpan.slice(text), 'tomorrow at 8pm');
    });

    test('words between a date and a time keep them separate', () {
      final all = TemporalResolver.resolve(
        'Friday is the deadline and 8pm is dinner',
        capturedAt: captured,
        utcOffset: offset,
      );
      expect(all, hasLength(2));
    });
  });

  group('durations', () {
    test('in 2 hours is an exact instant', () {
      final r = one('back in 2 hours')!;
      expect(r.instant, captured.add(const Duration(hours: 2)));
      expect(r.granularity, DueGranularity.time);
    });

    test('in 45 minutes, in an hour, in half an hour', () {
      expect(one('in 45 minutes')!.instant, captured.add(const Duration(minutes: 45)));
      expect(one('in an hour')!.instant, captured.add(const Duration(hours: 1)));
      expect(one('in half an hour')!.instant, captured.add(const Duration(minutes: 30)));
    });

    test('in N days and weeks are calendar days at day granularity', () {
      expect(local('in 2 days'), '2026-11-26 00:00');
      expect(local('in 3 weeks'), '2026-12-15 00:00');
      expect(local('in a week'), '2026-12-01 00:00');
      expect(one('in 2 days')!.granularity, DueGranularity.day);
    });

    test('absurd counts are ignored', () {
      expect(one('in 99999 days'), isNull);
      expect(one('in 0 hours'), isNull);
    });
  });

  group('time zones and calendar edges', () {
    test('the same instant is a different local day in different zones', () {
      final lateUtc = DateTime.utc(2026, 11, 24, 23, 30);
      expect(local('tomorrow', at: lateUtc, off: const Duration(hours: -4)), '2026-11-25 00:00');
      expect(
        local('tomorrow', at: lateUtc, off: const Duration(hours: 5, minutes: 45)),
        '2026-11-26 00:00',
      );
    });

    test('tomorrow across a month end, year end and leap day', () {
      expect(
        local('tomorrow', at: DateTime.utc(2026, 12, 31, 12), off: Duration.zero),
        '2027-01-01 00:00',
      );
      expect(
        local('tomorrow', at: DateTime.utc(2028, 2, 28, 12), off: Duration.zero),
        '2028-02-29 00:00',
      );
      expect(
        local('tomorrow', at: DateTime.utc(2027, 2, 28, 12), off: Duration.zero),
        '2027-03-01 00:00',
      );
    });

    test('in 1 week across the US daylight-saving change keeps the local date', () {
      // 2026-11-01 is the fall-back date in the US. Calendar arithmetic, not 168 hours.
      expect(
        local('in 1 week', at: DateTime.utc(2026, 10, 28, 12), off: const Duration(hours: -4)),
        '2026-11-04 00:00',
      );
    });
  });
}
