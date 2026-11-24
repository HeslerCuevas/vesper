@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/arbitraries.dart';
import '../support/pbt.dart';

/// PBT P7 (Requirement 8.1): relative and absolute phrases resolve on or after the
/// capture date, land on the named weekday, do not depend on the time of day, and stay
/// correct for any UTC offset (including +05:45 and -12:00), so a daylight-saving jump
/// that changes the offset between two captures cannot move a resolved calendar date.
void main() {
  configurePbt();

  const weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Offsets from -12:00 to +14:00 in minutes, with the awkward ones as edge cases.
  final offsetArb = combine2(integer(min: 0, max: 5), integer(min: -12 * 60, max: 14 * 60)).map((
    p,
  ) {
    const edges = [0, 345, 330, -210, -12 * 60, 14 * 60];
    return Duration(minutes: p.$1 == 0 ? edges[p.$2.abs() % edges.length] : p.$2);
  });

  DateTime localOf(DateTime instant, Duration offset) {
    final w = instant.toUtc().add(offset);
    return DateTime.utc(w.year, w.month, w.day);
  }

  ResolvedTime resolveOne(String text, DateTime at, Duration offset) {
    final r = TemporalResolver.first(text, capturedAt: at, utcOffset: offset);
    expect(r, isNotNull, reason: '"$text" at $at offset $offset should resolve');
    return r!;
  }

  // ----------------------------------------------------------- phrase generators

  final weekdayPhraseArb = combine3(
    constantFrom(['', 'this ', 'next ', 'on ']),
    integer(min: 0, max: 6),
    boolean(),
  ).map((p) => (qualifier: p.$1, weekday: p.$2, phrase: '${p.$1}${weekdayNames[p.$2]}'));

  final relativeArb = combine2(
    constantFrom(['today', 'tomorrow', 'day after tomorrow']),
    constantFrom([0, 1, 2]),
  ).map((p) => p.$1);

  final inDaysArb = combine2(
    integer(min: 1, max: 400),
    constantFrom(['day', 'week']),
  ).map((p) => (n: p.$1, unit: p.$2, phrase: 'in ${p.$1} ${p.$2}${p.$1 == 1 ? '' : 's'}'));

  const monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  // Days 1..28 exist in every month, so every generated date is valid.
  final monthDayArb =
      combine3(integer(min: 1, max: 12), integer(min: 1, max: 28), integer(min: 0, max: 3)).map((
        p,
      ) {
        final (m, d, style) = p;
        final name = monthNames[m - 1];
        final phrase = switch (style) {
          0 => '$name $d',
          1 => '${name.substring(0, 3)} $d',
          2 => '$d $name',
          _ => '${m.toString().padLeft(2, '0')}/${d.toString().padLeft(2, '0')}',
        };
        return (month: m, day: d, phrase: phrase);
      });

  final timeArb = combine3(integer(min: 1, max: 12), integer(min: 0, max: 59), boolean()).map((p) {
    final (h, min, pm) = p;
    final mm = min.toString().padLeft(2, '0');
    final minutes = (h % 12 + (pm ? 12 : 0)) * 60 + min;
    return (phrase: '$h:$mm ${pm ? 'pm' : 'am'}', minutes: minutes);
  });

  // ---------------------------------------------------------------- properties

  property('property: no resolved phrase lands before the capture date', () {
    final phraseArb = combine4(
      weekdayPhraseArb.map((w) => w.phrase),
      relativeArb,
      inDaysArb.map((d) => d.phrase),
      monthDayArb.map((d) => d.phrase),
    );
    forAll(combine4(instantArb(), offsetArb, phraseArb, integer(min: 0, max: 3)), (p) {
      final (at, offset, phrases, pick) = p;
      final phrase = [phrases.$1, phrases.$2, phrases.$3, phrases.$4][pick];
      final r = resolveOne(phrase, at, offset);
      final captureDate = localOf(at, offset);
      expect(
        localOf(r.instant, offset).isBefore(captureDate),
        isFalse,
        reason: '"$phrase" resolved to ${r.instant} before $captureDate',
      );
    });
  });

  property('property: weekday phrases land on the named weekday', () {
    forAll(combine3(instantArb(), offsetArb, weekdayPhraseArb), (p) {
      final (at, offset, w) = p;
      final r = resolveOne(w.phrase, at, offset);
      // DateTime.weekday: Monday = 1 ... Sunday = 7.
      expect(localOf(r.instant, offset).weekday, w.weekday + 1, reason: w.phrase);
    });
  });

  property('property: weekday distance stays inside its documented window', () {
    forAll(combine3(instantArb(), offsetArb, weekdayPhraseArb), (p) {
      final (at, offset, w) = p;
      final r = resolveOne(w.phrase, at, offset);
      final days = localOf(r.instant, offset).difference(localOf(at, offset)).inDays;
      switch (w.qualifier) {
        case 'this ':
          expect(days, inInclusiveRange(0, 6), reason: w.phrase);
        case 'next ':
          expect(days, inInclusiveRange(1, 13), reason: w.phrase);
          // The Monday-to-Sunday week after the capture's own week.
          final captureDate = localOf(at, offset);
          final mondayOfNextWeek = captureDate.add(Duration(days: 8 - captureDate.weekday));
          final target = localOf(r.instant, offset);
          expect(target.difference(mondayOfNextWeek).inDays, inInclusiveRange(0, 6));
        default:
          expect(days, inInclusiveRange(1, 7), reason: w.phrase);
      }
    });
  });

  property('property: resolution does not depend on the time of day', () {
    final dayPhraseArb = combine4(
      weekdayPhraseArb.map((w) => w.phrase),
      relativeArb,
      inDaysArb.map((d) => d.phrase),
      monthDayArb.map((d) => d.phrase),
    );
    forAll(
      combine5(
        instantArb(),
        offsetArb,
        dayPhraseArb,
        integer(min: 0, max: 3),
        combine2(integer(min: 0, max: 1439), integer(min: 0, max: 1439)),
      ),
      (p) {
        final (base, offset, phrases, pick, minutes) = p;
        final phrase = [phrases.$1, phrases.$2, phrases.$3, phrases.$4][pick];
        final day = localOf(base, offset);
        // Two captures on the same local day at different times of day.
        DateTime at(int minute) =>
            DateTime.utc(day.year, day.month, day.day, minute ~/ 60, minute % 60).subtract(offset);
        final a = resolveOne(phrase, at(minutes.$1), offset);
        final b = resolveOne(phrase, at(minutes.$2), offset);
        expect(a.instant, b.instant, reason: '"$phrase" on $day, minutes $minutes');
        expect(a.granularity, b.granularity);
      },
    );
  });

  property('property: the same local moment resolves to the same local date in any zone', () {
    forAll(combine4(instantArb(), offsetArb, offsetArb, weekdayPhraseArb.map((w) => w.phrase)), (
      p,
    ) {
      final (base, offsetA, offsetB, phrase) = p;
      // The same wall-clock reading, captured under two different offsets (what a
      // daylight-saving jump does to the offset).
      final wall = base.toUtc();
      final atA = wall.subtract(offsetA);
      final atB = wall.subtract(offsetB);
      final a = resolveOne(phrase, atA, offsetA);
      final b = resolveOne(phrase, atB, offsetB);
      expect(localOf(a.instant, offsetA), localOf(b.instant, offsetB));
      // The real instants differ by exactly the offset difference.
      expect(b.instant.difference(a.instant), offsetA - offsetB);
    });
  });

  property('property: "in N days/weeks" is exact calendar arithmetic', () {
    forAll(combine3(instantArb(), offsetArb, inDaysArb), (p) {
      final (at, offset, d) = p;
      final r = resolveOne(d.phrase, at, offset);
      final captureDate = localOf(at, offset);
      final expected = DateTime.utc(
        captureDate.year,
        captureDate.month,
        captureDate.day + (d.unit == 'week' ? d.n * 7 : d.n),
      );
      expect(localOf(r.instant, offset), expected, reason: d.phrase);
      expect(r.granularity, DueGranularity.day);
    });
  });

  property('property: explicit month and day resolve to that month and day, within a year', () {
    forAll(combine3(instantArb(), offsetArb, monthDayArb), (p) {
      final (at, offset, d) = p;
      final r = resolveOne(d.phrase, at, offset);
      final date = localOf(r.instant, offset);
      final captureDate = localOf(at, offset);
      expect(date.month, d.month, reason: d.phrase);
      expect(date.day, d.day, reason: d.phrase);
      expect(date.isBefore(captureDate), isFalse);
      expect(date.difference(captureDate).inDays, lessThan(366));
    });
  });

  property('property: a time written after a date keeps that date and sets the time', () {
    forAll(combine4(instantArb(), offsetArb, monthDayArb, timeArb), (p) {
      final (at, offset, d, t) = p;
      final dateOnly = resolveOne(d.phrase, at, offset);
      final both = resolveOne('${d.phrase} at ${t.phrase}', at, offset);
      expect(localOf(both.instant, offset), localOf(dateOnly.instant, offset));
      expect(both.granularity, DueGranularity.time);
      final w = both.wallClock(offset);
      expect(w.hour * 60 + w.minute, t.minutes);
    });
  });

  property('property: a time with no date is always in the future', () {
    forAll(combine3(instantArb(), offsetArb, timeArb), (p) {
      final (at, offset, t) = p;
      final r = resolveOne('at ${t.phrase}', at, offset);
      expect(r.instant.isAfter(at.toUtc()), isTrue, reason: 'at ${t.phrase} from $at');
      expect(r.instant.difference(at.toUtc()).inHours, lessThanOrEqualTo(24));
    });
  });

  property('property: arbitrary text never throws and spans stay inside the text', () {
    forAll(combine3(instantArb(), offsetArb, textArb(maxLength: 200)), (p) {
      final (at, offset, text) = p;
      final found = TemporalResolver.resolve(text, capturedAt: at, utcOffset: offset);
      for (final r in found) {
        expect(r.sourceSpan.start, greaterThanOrEqualTo(0));
        expect(r.sourceSpan.end, lessThanOrEqualTo(text.length));
        expect(r.instant.isUtc, isTrue);
      }
    });
  });
}
