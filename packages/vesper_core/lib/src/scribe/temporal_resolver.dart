import '../model/action_item.dart' show DueGranularity;
import 'char_span.dart';

/// A date or time found in text and resolved against a capture moment.
class ResolvedTime {
  const ResolvedTime({required this.instant, required this.granularity, required this.sourceSpan});

  /// The resolved moment, in UTC. For [DueGranularity.day] this is the start of the
  /// named local day; for [DueGranularity.time] it is the exact minute.
  final DateTime instant;
  final DueGranularity granularity;

  /// Where the phrase was written, e.g. "tomorrow at 8pm".
  final CharSpan sourceSpan;

  /// The local wall-clock reading of [instant] as a UTC-flagged `DateTime`, so its
  /// year, month, day and weekday are the local ones. Pass the offset used to resolve.
  DateTime wallClock(Duration utcOffset) => instant.toUtc().add(utcOffset);

  @override
  String toString() => 'ResolvedTime($instant, $granularity, $sourceSpan)';
}

/// Resolves natural date and time phrases against `(captureInstant, utcOffset)`
/// (Requirement 8.1, PBT P7). Shared with spec 05.
///
/// Grammar (case-insensitive, English):
/// - `today`, `tomorrow`, `day after tomorrow`, `tonight` (20:00)
/// - weekdays: `Friday`, `this Friday`, `next Friday`
/// - `Dec 4`, `December 4th, 2026`, `4 Dec`, `4th of December`, `12/04`, `12/04/2026`,
///   `2026-12-04`
/// - times: `8pm`, `8:30 p.m.`, `20:15`, `noon`, `midnight`
/// - `in N minutes|hours|days|weeks` (and `in an hour`, `in half an hour`)
/// - a date and a time together, in either order ("tomorrow at 8pm", "5pm Friday")
///
/// Every calendar step is done on local dates, never by adding multiples of 24 hours,
/// so month ends, leap days and unusual UTC offsets (`+05:45`) resolve to the right day.
/// [utcOffset] is the offset in force at capture. A target that falls on the other side
/// of a daylight-saving change is not corrected here: the backend re-checks it with a
/// time-zone database and `vesper_core` re-validates the result.
///
/// Weekday rules, with `L` the local capture date:
/// - bare (`Friday`, `on Friday`): the next one strictly after `L`, 1 to 7 days ahead.
/// - `this Friday`: the next one on or after `L`, 0 to 6 days ahead.
/// - `next Friday`: that weekday in the calendar week (Monday to Sunday) after the one
///   containing `L`, 1 to 13 days ahead.
///
/// A date without a year that already passed this year resolves to next year. A time
/// with no date means the next time it occurs after the capture.
abstract final class TemporalResolver {
  /// Every date/time phrase in [text], in reading order, as resolved moments.
  static List<ResolvedTime> resolve(
    String text, {
    required DateTime capturedAt,
    required Duration utcOffset,
  }) {
    if (text.isEmpty) return const [];
    final captured = capturedAt.toUtc();
    final local = captured.add(utcOffset);
    final today = DateTime.utc(local.year, local.month, local.day);
    final nowMinute = local.hour * 60 + local.minute;

    final atoms = <_Atom>[
      ..._relativeDays(text, today),
      ..._weekdays(text, today),
      ..._monthDay(text, today),
      ..._numericDates(text, today),
      ..._isoDates(text),
      ..._times(text),
      ..._durations(text, captured, today),
    ]..sort((a, b) => a.span.start.compareTo(b.span.start));

    // Drop atoms that overlap an earlier (or longer, on a tie) one.
    final kept = <_Atom>[];
    for (final a in atoms) {
      if (kept.isNotEmpty && kept.last.span.overlaps(a.span)) {
        if (a.span.length > kept.last.span.length) kept.last = a;
        continue;
      }
      kept.add(a);
    }

    final out = <ResolvedTime>[];
    for (var i = 0; i < kept.length; i++) {
      final a = kept[i];
      if (a.direct != null) {
        out.add(a.direct!);
        continue;
      }
      final next = i + 1 < kept.length ? kept[i + 1] : null;
      final canPair = next != null && next.direct == null && _joins(text, a.span, next.span);

      if (a.day != null && a.minute == null) {
        if (canPair && next.day == null && next.minute != null) {
          out.add(_timed(a.day!, next.minute!, a.span.union(next.span), utcOffset));
          i++;
        } else {
          out.add(_dayOnly(a.day!, a.span, utcOffset));
        }
      } else if (a.day == null && a.minute != null) {
        if (canPair && next.minute == null && next.day != null) {
          out.add(_timed(next.day!, a.minute!, a.span.union(next.span), utcOffset));
          i++;
        } else {
          final day = a.minute! > nowMinute ? today : _addDays(today, 1);
          out.add(_timed(day, a.minute!, a.span, utcOffset));
        }
      } else if (a.day != null && a.minute != null) {
        out.add(_timed(a.day!, a.minute!, a.span, utcOffset));
      }
    }
    return out;
  }

  /// The first phrase in [text], or null.
  static ResolvedTime? first(
    String text, {
    required DateTime capturedAt,
    required Duration utcOffset,
  }) {
    final all = resolve(text, capturedAt: capturedAt, utcOffset: utcOffset);
    return all.isEmpty ? null : all.first;
  }

  /// The local calendar date (UTC-flagged, midnight) of [capturedAt] under [utcOffset].
  static DateTime localDate(DateTime capturedAt, Duration utcOffset) {
    final local = capturedAt.toUtc().add(utcOffset);
    return DateTime.utc(local.year, local.month, local.day);
  }

  /// Adds [days] calendar days to a UTC-flagged local date. Calendar arithmetic, so it
  /// is exact across month ends, leap days and years.
  static DateTime addCalendarDays(DateTime localDay, int days) => _addDays(localDay, days);

  /// Converts a local wall-clock reading (UTC-flagged) to the real instant.
  static DateTime toInstant(DateTime wallClock, Duration utcOffset) =>
      wallClock.subtract(utcOffset);

  // ------------------------------------------------------------------- atoms

  static List<_Atom> _relativeDays(String text, DateTime today) => [
    for (final m in _relativeDayRe.allMatches(text))
      _relativeDayAtom(m.group(1)!.toLowerCase(), CharSpan(m.start, m.end), today),
  ];

  static _Atom _relativeDayAtom(String word, CharSpan span, DateTime today) {
    switch (word) {
      case 'tonight':
        return _Atom(span, day: today, minute: 20 * 60);
      case 'today':
        return _Atom(span, day: today);
      case 'day after tomorrow':
        return _Atom(span, day: _addDays(today, 2));
      default: // tomorrow, tmrw
        return _Atom(span, day: _addDays(today, 1));
    }
  }

  static List<_Atom> _weekdays(String text, DateTime today) {
    final out = <_Atom>[];
    for (final m in _weekdayRe.allMatches(text)) {
      final qualifier = m.group(1)?.toLowerCase();
      final target = _weekdayNumbers[m.group(2)!.toLowerCase()]!;
      final ahead = (target - today.weekday) % 7; // 0..6
      final int days;
      if (qualifier == 'next') {
        final toNextMonday = 8 - today.weekday; // 1..7
        days = toNextMonday + (target - 1);
      } else if (qualifier == 'this') {
        days = ahead;
      } else {
        days = ahead == 0 ? 7 : ahead;
      }
      out.add(_Atom(CharSpan(m.start, m.end), day: _addDays(today, days)));
    }
    return out;
  }

  static List<_Atom> _monthDay(String text, DateTime today) {
    final out = <_Atom>[];
    for (final m in _monthFirstRe.allMatches(text)) {
      final day = _yearlessOrDated(
        month: _months[m.group(1)!.toLowerCase().replaceAll('.', '')]!,
        day: int.parse(m.group(2)!),
        year: m.group(3) == null ? null : int.parse(m.group(3)!),
        today: today,
      );
      if (day != null) out.add(_Atom(CharSpan(m.start, m.end), day: day));
    }
    for (final m in [..._dayFirstRe.allMatches(text), ..._dayFirstMayRe.allMatches(text)]) {
      final day = _yearlessOrDated(
        month: _months[m.group(2)!.toLowerCase()]!,
        day: int.parse(m.group(1)!),
        year: m.group(3) == null ? null : int.parse(m.group(3)!),
        today: today,
      );
      if (day != null) out.add(_Atom(CharSpan(m.start, m.end), day: day));
    }
    return out;
  }

  static List<_Atom> _numericDates(String text, DateTime today) {
    final out = <_Atom>[];
    for (final m in _numericRe.allMatches(text)) {
      var a = int.parse(m.group(1)!);
      var b = int.parse(m.group(2)!);
      // US order first (12/04 is Dec 4). Fall back to day/month only when the first
      // number cannot be a month.
      if (a > 12 && b <= 12) {
        final t = a;
        a = b;
        b = t;
      }
      final yearText = m.group(3);
      int? year;
      if (yearText != null) {
        year = int.parse(yearText);
        if (yearText.length == 2) year += 2000;
      }
      final day = _yearlessOrDated(month: a, day: b, year: year, today: today);
      if (day != null) out.add(_Atom(CharSpan(m.start, m.end), day: day));
    }
    return out;
  }

  static List<_Atom> _isoDates(String text) {
    final out = <_Atom>[];
    for (final m in _isoRe.allMatches(text)) {
      final y = int.parse(m.group(1)!);
      if (y < 2000 || y > 2199) continue;
      final day = _validDate(y, int.parse(m.group(2)!), int.parse(m.group(3)!));
      if (day != null) out.add(_Atom(CharSpan(m.start, m.end), day: day));
    }
    return out;
  }

  static List<_Atom> _times(String text) {
    final out = <_Atom>[];
    for (final m in _ampmRe.allMatches(text)) {
      final hour = int.parse(m.group(1)!);
      final minute = m.group(2) == null ? 0 : int.parse(m.group(2)!);
      if (hour < 1 || hour > 12 || minute > 59) continue;
      final pm = m.group(3)!.toLowerCase().startsWith('p');
      out.add(_Atom(CharSpan(m.start, m.end), minute: (hour % 12 + (pm ? 12 : 0)) * 60 + minute));
    }
    for (final m in _clockRe.allMatches(text)) {
      out.add(
        _Atom(
          CharSpan(m.start, m.end),
          minute: int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!),
        ),
      );
    }
    for (final m in _noonRe.allMatches(text)) {
      final noon = m.group(1)!.toLowerCase() == 'noon';
      out.add(_Atom(CharSpan(m.start, m.end), minute: noon ? 12 * 60 : 0));
    }
    return out;
  }

  static List<_Atom> _durations(String text, DateTime captured, DateTime today) {
    final out = <_Atom>[];
    for (final m in _inRe.allMatches(text)) {
      final span = CharSpan(m.start, m.end);
      if (m.group(4) != null) {
        out.add(_Atom(span, direct: _direct(captured.add(const Duration(minutes: 30)), span)));
        continue;
      }
      final n = m.group(1) != null
          ? int.parse(m.group(1)!)
          : _numberWords[m.group(2)!.toLowerCase()]!;
      final unit = m.group(3)!.toLowerCase();
      if (unit.startsWith('min')) {
        if (n == 0 || n > 100000) continue;
        out.add(_Atom(span, direct: _direct(captured.add(Duration(minutes: n)), span)));
      } else if (unit.startsWith('h')) {
        if (n == 0 || n > 10000) continue;
        out.add(_Atom(span, direct: _direct(captured.add(Duration(hours: n)), span)));
      } else {
        final weeks = unit.startsWith('w');
        if (n == 0 || n > (weeks ? 520 : 3650)) continue;
        out.add(_Atom(span, day: _addDays(today, weeks ? n * 7 : n)));
      }
    }
    return out;
  }

  static ResolvedTime _direct(DateTime instant, CharSpan span) =>
      ResolvedTime(instant: instant, granularity: DueGranularity.time, sourceSpan: span);

  // ----------------------------------------------------------------- helpers

  static ResolvedTime _dayOnly(DateTime day, CharSpan span, Duration utcOffset) => ResolvedTime(
    instant: toInstant(day, utcOffset),
    granularity: DueGranularity.day,
    sourceSpan: span,
  );

  static ResolvedTime _timed(DateTime day, int minute, CharSpan span, Duration utcOffset) =>
      ResolvedTime(
        instant: toInstant(day.add(Duration(minutes: minute)), utcOffset),
        granularity: DueGranularity.time,
        sourceSpan: span,
      );

  static DateTime _addDays(DateTime day, int days) =>
      DateTime.utc(day.year, day.month, day.day + days);

  static DateTime? _validDate(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final date = DateTime.utc(y, m, d);
    return date.month == m && date.day == d ? date : null;
  }

  /// With an explicit [year] the date is taken as written. Without one, the next
  /// occurrence on or after [today] (Feb 29 waits for the next leap year).
  static DateTime? _yearlessOrDated({
    required int month,
    required int day,
    required int? year,
    required DateTime today,
  }) {
    if (year != null) {
      if (year < 2000 || year > 2199) return null;
      return _validDate(year, month, day);
    }
    for (var y = today.year; y <= today.year + 8; y++) {
      final candidate = _validDate(y, month, day);
      if (candidate != null && !candidate.isBefore(today)) return candidate;
    }
    return null;
  }

  static bool _joins(String text, CharSpan a, CharSpan b) {
    if (b.start < a.end) return false;
    return _connectorRe.hasMatch(text.substring(a.end, b.start));
  }

  // ---------------------------------------------------------------- patterns

  static const _monthNames =
      'january|february|march|april|may|june|july|august|september|october|november|december|'
      'jan|feb|mar|apr|jun|jul|aug|sept|sep|oct|nov|dec';
  static const _ordinal = '(?:st|nd|rd|th)?';
  static const _year = r'(?:,?\s+((?:20|21)\d{2})(?!\d))?';

  static final _relativeDayRe = RegExp(
    r'\b(day after tomorrow|tomorrow|tmrw|tonight|today)\b',
    caseSensitive: false,
  );

  static final _weekdayRe = RegExp(
    r'\b(?:(next|this)\s+)?(monday|tuesday|wednesday|thursday|friday|saturday|sunday|'
    r'mon|tues|tue|wed|thurs|thur|thu|fri)\b',
    caseSensitive: false,
  );

  static final _monthFirstRe = RegExp(
    '\\b($_monthNames)\\.?\\s+(\\d{1,2})$_ordinal(?![\\w:/])$_year',
    caseSensitive: false,
  );

  // "may" is excluded from the day-first form: "2 may be" is not a date. A capitalized
  // "27 May" is read as a date by the separate pattern below.
  static final _dayFirstMayRe = RegExp(
    '(?<![\\d/:.\$-])(\\d{1,2})$_ordinal\\s+(?:of\\s+)?(May)\\b\\.?$_year',
  );

  static final _dayFirstRe = RegExp(
    '(?<![\\d/:.\$-])(\\d{1,2})$_ordinal\\s+(?:of\\s+)?'
    '(january|february|march|april|june|july|august|september|october|november|december|'
    'jan|feb|mar|apr|jun|jul|aug|sept|sep|oct|nov|dec)\\b\\.?$_year',
    caseSensitive: false,
  );

  static final _numericRe = RegExp(
    r'(?<![\d/.:$-])(\d{1,2})/(\d{1,2})(?:/(\d{4}|\d{2}))?(?![\d/])'
    r'(?!\s*(?:cups?|tsp|tbsp|teaspoons?|tablespoons?|lbs?|oz|inch(?:es)?|miles?|km|kg|ml|'
    r'liters?|litres?|%|of|x)\b)',
    caseSensitive: false,
  );

  static final _isoRe = RegExp(r'(?<![\d-])(\d{4})-(\d{2})-(\d{2})(?![\d-])');

  static final _ampmRe = RegExp(
    r'(?<![\d:.])(\d{1,2})(?::(\d{2}))?\s*(a\.?m\.?|p\.?m\.?)(?![a-z])',
    caseSensitive: false,
  );

  static final _clockRe = RegExp(
    r'(?<![\d:.])([01]?\d|2[0-3]):([0-5]\d)(?![\d:])(?!\s*(?:a\.?m\.?|p\.?m\.?)(?![a-z]))',
    caseSensitive: false,
  );

  static final _noonRe = RegExp(r'\b(noon|midnight)\b', caseSensitive: false);

  static final _inRe = RegExp(
    r'\b(?:in|within)\s+(?:(?:(\d{1,5})|(an?|one|two|three|four|five|six|seven|eight|nine|ten|'
    r'eleven|twelve))\s*(minutes?|mins?|hours?|hrs?|days?|weeks?)|(half an hour))\b',
    caseSensitive: false,
  );

  static final _connectorRe = RegExp(
    r'^\s*(?:,|@|at|on|by|around|from)?\s*$',
    caseSensitive: false,
  );

  static const _months = <String, int>{
    'january': 1,
    'jan': 1,
    'february': 2,
    'feb': 2,
    'march': 3,
    'mar': 3,
    'april': 4,
    'apr': 4,
    'may': 5,
    'june': 6,
    'jun': 6,
    'july': 7,
    'jul': 7,
    'august': 8,
    'aug': 8,
    'september': 9,
    'sept': 9,
    'sep': 9,
    'october': 10,
    'oct': 10,
    'november': 11,
    'nov': 11,
    'december': 12,
    'dec': 12,
  };

  static const _weekdayNumbers = <String, int>{
    'monday': 1,
    'mon': 1,
    'tuesday': 2,
    'tues': 2,
    'tue': 2,
    'wednesday': 3,
    'wed': 3,
    'thursday': 4,
    'thurs': 4,
    'thur': 4,
    'thu': 4,
    'friday': 5,
    'fri': 5,
    'saturday': 6,
    'sunday': 7,
  };

  static const _numberWords = <String, int>{
    'a': 1,
    'an': 1,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
  };

  /// Numeric words and digits for a count, shared with the expiry detector.
  static int? parseCount(String word) => int.tryParse(word) ?? _numberWords[word.toLowerCase()];
}

/// One recognized phrase, before a date and a time are paired.
class _Atom {
  _Atom(this.span, {this.day, this.minute, this.direct});

  final CharSpan span;

  /// A local calendar date (UTC-flagged midnight), if the phrase names one.
  final DateTime? day;

  /// Minutes after local midnight, if the phrase names a time of day.
  final int? minute;

  /// A phrase that resolves on its own, such as "in 2 hours".
  final ResolvedTime? direct;
}
