import '../color/color_query.dart';
import '../model/common.dart';
import '../model/memory_card.dart';
import 'lexicons.dart';
import 'query_plan.dart';

/// A person the vault knows, for matching names in a query.
class KnownPerson {
  const KnownPerson(this.name, [this.aliases = const []]);

  final String name;
  final List<String> aliases;
}

/// The names in the vault a query may refer to: people (dossier names, aliases and person
/// entities) and the places captures were made.
class QueryVocabulary {
  const QueryVocabulary({this.people = const [], this.places = const []});

  final List<KnownPerson> people;
  final List<String> places;

  /// Reads people and places from [cards]. [dossiers] adds named people with aliases.
  factory QueryVocabulary.fromCards(
    Iterable<MemoryCard> cards, {
    Iterable<KnownPerson> dossiers = const [],
  }) {
    final people = <String, KnownPerson>{};
    final places = <String, String>{};
    void addPerson(KnownPerson p) {
      final key = p.name.trim().toLowerCase();
      if (key.isEmpty) return;
      final old = people[key];
      people[key] = old == null
          ? KnownPerson(p.name.trim(), p.aliases)
          : KnownPerson(old.name, {...old.aliases, ...p.aliases}.toList());
    }

    void addPlace(String? place) {
      final p = place?.trim();
      if (p == null || p.isEmpty) return;
      places.putIfAbsent(p.toLowerCase(), () => p);
    }

    for (final d in dossiers) {
      addPerson(d);
    }
    for (final card in cards) {
      addPlace(card.contextStamp.locationName);
      for (final e in card.entities) {
        if (e.type == EntityType.person) addPerson(KnownPerson(e.name));
        if (e.type == EntityType.place) addPlace(e.name);
      }
    }
    final sortedPeople = people.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    final sortedPlaces = places.values.toList()..sort();
    return QueryVocabulary(people: sortedPeople, places: sortedPlaces);
  }
}

/// Reads a search query the way people remember (spec 04, Requirements 2, 3 and 4): time
/// ("last Tuesday"), kind ("voice notes"), looks ("dark purple", "receipt"), mood ("things
/// that inspired me"), weather ("while it was raining"), time of day ("at night"), people and
/// places. Each extractor takes its phrase out of the query, so what remains is the text to
/// search for.
///
/// Time is read relative to [parse]'s `now` and `utcOffset`, never the device clock, so the
/// same query gives the same plan anywhere.
class QueryParser {
  const QueryParser({this.vocabulary = const QueryVocabulary()});

  final QueryVocabulary vocabulary;

  QueryPlan parse(String query, {required DateTime now, Duration utcOffset = Duration.zero}) {
    final lower = query.toLowerCase();
    final scan = _Scan(lower);
    final time = _Time(now.toUtc(), utcOffset);

    final range = _extractTime(scan, time);
    final modalities = _extractModalities(scan);
    final layout = _extractLayout(scan);
    final colors = [
      for (final m in ColorQuery.findAll(lower)) ?scan.takeSpan(m.span.start, m.span.end, m.target),
    ];
    final moods = _extractMoods(scan);
    final weather = _extractWeather(scan);
    final dayParts = _extractDayParts(scan, range?.extraDayPart);
    final people = _extractPeople(scan);
    final places = _extractPlaces(scan);

    return QueryPlan(
      original: query,
      terms: _terms(scan),
      timeRange: range?.range,
      timeLabel: range?.label,
      modalities: modalities,
      people: people,
      places: places,
      weather: weather?.conditions ?? const {},
      weatherLabel: weather?.label,
      dayParts: dayParts,
      moods: moods,
      colors: colors,
      layoutTags: layout,
      isQuestion: isQuestion(query),
    );
  }

  // ------------------------------------------------------------------ question

  static const _interrogatives = {
    'what',
    'when',
    'where',
    'who',
    'whom',
    'whose',
    'why',
    'how',
    'which',
    'did',
    'does',
    'is',
    'are',
    'was',
    'were',
    'can',
    'could',
    'should',
    'would',
  };

  /// Whether [query] asks a question (Requirement 6.1): it ends with "?", starts with an
  /// interrogative, or asks for "all", "every" or a "list".
  static bool isQuestion(String query) {
    final trimmed = query.trim();
    if (trimmed.length < 2) return false;
    if (trimmed.endsWith('?')) return true;
    final lower = trimmed.toLowerCase();
    final words = RegExp(r"[a-z']+").allMatches(lower).map((m) => m.group(0)!).toList();
    if (words.length >= 3 && _interrogatives.contains(words.first)) return true;
    if (words.length >= 3 && (words.contains('all') || words.contains('every'))) return true;
    return words.length >= 2 && words.first == 'list';
  }

  // --------------------------------------------------------------------- time

  _TimeHit? _extractTime(_Scan scan, _Time t) {
    for (final rule in _timeRules) {
      for (final m in rule.pattern.allMatches(scan.lower)) {
        if (!scan.isFree(m.start, m.end)) continue;
        final hit = rule.resolve(m, t);
        if (hit == null) continue;
        scan.mark(m.start, m.end);
        return hit;
      }
    }
    return null;
  }

  static const _numberWords = {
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

  static const _weekdays = {
    'monday': 1,
    'tuesday': 2,
    'wednesday': 3,
    'thursday': 4,
    'friday': 5,
    'saturday': 6,
    'sunday': 7,
  };

  static const _months = {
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

  static const _monthNames = [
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

  static int _count(String word) => int.tryParse(word) ?? _numberWords[word] ?? 1;

  static const _countPattern =
      r'(\d{1,3}|an?|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)';

  static final List<_TimeRule> _timeRules = [
    // "3 weeks ago", "2 days ago"
    _TimeRule(RegExp('\\b$_countPattern\\s+(day|week|month|year)s?\\s+ago\\b'), (m, t) {
      final n = _count(m.group(1)!);
      final unit = m.group(2)!;
      switch (unit) {
        case 'day':
          final day = t.addDays(t.today, -n);
          return _TimeHit(t.range(day, t.addDays(day, 1)), n == 1 ? 'Yesterday' : '$n days ago');
        case 'week':
          final centre = t.addDays(t.today, -7 * n);
          return _TimeHit(
            t.range(t.addDays(centre, -3), t.addDays(centre, 4)),
            n == 1 ? 'A week ago' : '$n weeks ago',
          );
        case 'month':
          final centre = t.addMonths(t.today, -n);
          return _TimeHit(
            t.range(t.addDays(centre, -7), t.addDays(centre, 8)),
            n == 1 ? 'A month ago' : '$n months ago',
          );
        default:
          final centre = t.addMonths(t.today, -12 * n);
          return _TimeHit(
            t.range(t.addDays(centre, -30), t.addDays(centre, 31)),
            n == 1 ? 'A year ago' : '$n years ago',
          );
      }
    }),
    // "past 3 days", "last two weeks"
    _TimeRule(
      RegExp('\\b(?:(?:in|over) the )?(?:past|last)\\s+$_countPattern\\s+(day|week|month)s\\b'),
      (m, t) {
        final n = _count(m.group(1)!);
        final unit = m.group(2)!;
        final start = switch (unit) {
          'day' => t.addDays(t.today, -n),
          'week' => t.addDays(t.today, -7 * n),
          _ => t.addMonths(t.today, -n),
        };
        return _TimeHit(t.range(start, t.addDays(t.today, 1)), 'Past $n ${unit}s');
      },
    ),
    // "this week", "last month", "this weekend"
    _TimeRule(RegExp(r'\b(this|last)\s+(week|month|year|weekend)\b'), (m, t) {
      final last = m.group(1) == 'last';
      switch (m.group(2)!) {
        case 'week':
          final monday = t.addDays(t.today, 1 - t.today.weekday + (last ? -7 : 0));
          return _TimeHit(t.range(monday, t.addDays(monday, 7)), last ? 'Last week' : 'This week');
        case 'month':
          final first = DateTime.utc(t.today.year, t.today.month - (last ? 1 : 0));
          final next = DateTime.utc(first.year, first.month + 1);
          return _TimeHit(t.range(first, next), last ? 'Last month' : 'This month');
        case 'year':
          final year = t.today.year - (last ? 1 : 0);
          return _TimeHit(
            t.range(DateTime.utc(year), DateTime.utc(year + 1)),
            last ? 'Last year' : 'This year',
          );
        default:
          final thisSaturday = t.addDays(t.today, 6 - t.today.weekday);
          // The weekend that ended most recently is the one before the coming Saturday.
          final saturday = last ? t.addDays(thisSaturday, -7) : thisSaturday;
          return _TimeHit(
            t.range(saturday, t.addDays(saturday, 2)),
            last ? 'Last weekend' : 'This weekend',
          );
      }
    }),
    // "last Tuesday", "on Friday", "this Monday"
    _TimeRule(RegExp('\\b(last|this|on)\\s+(${_weekdays.keys.join('|')})\\b'), (m, t) {
      final target = _weekdays[m.group(2)!]!;
      var back = (t.today.weekday - target) % 7; // 0..6 days back
      if (m.group(1) == 'last' && back == 0) back = 7;
      final day = t.addDays(t.today, -back);
      final name = m.group(2)!;
      final label =
          '${m.group(1) == 'last' ? 'Last ' : 'On '}${name[0].toUpperCase()}${name.substring(1)}';
      return _TimeHit(t.range(day, t.addDays(day, 1)), label);
    }),
    // "in October", "in october 2025", "october 2026"
    _TimeRule(
      RegExp(
        '\\b(?:(?:in|during|back in|from)\\s+(${_months.keys.join('|')})(?:\\s+(20\\d\\d))?|(${_months.keys.join('|')})\\s+(20\\d\\d))\\b',
      ),
      (m, t) {
        final month = _months[m.group(1) ?? m.group(3)]!;
        final explicit = int.tryParse(m.group(2) ?? m.group(4) ?? '');
        final year = explicit ?? (month <= t.today.month ? t.today.year : t.today.year - 1);
        return _TimeHit(
          t.range(DateTime.utc(year, month), DateTime.utc(year, month + 1)),
          explicit == null ? _monthNames[month - 1] : '${_monthNames[month - 1]} $explicit',
        );
      },
    ),
    // "in 2025"
    _TimeRule(RegExp(r'\bin\s+(20\d\d)\b'), (m, t) {
      final year = int.parse(m.group(1)!);
      return _TimeHit(t.range(DateTime.utc(year), DateTime.utc(year + 1)), '$year');
    }),
    // "last night", "this morning"
    _TimeRule(RegExp(r'\blast night\b'), (m, t) {
      final yesterday = t.addDays(t.today, -1);
      return _TimeHit(
        t.range(yesterday.add(const Duration(hours: 18)), t.today.add(const Duration(hours: 6))),
        'Last night',
        extraDayPart: DayPart.night,
      );
    }),
    _TimeRule(RegExp(r'\bthis (morning|afternoon|evening)\b'), (m, t) {
      final part = DayPart.values.byName(m.group(1)!);
      return _TimeHit(
        t.range(t.today, t.addDays(t.today, 1)),
        'This ${m.group(1)}',
        extraDayPart: part,
      );
    }),
    // "yesterday", "today", "the day before yesterday"
    _TimeRule(RegExp(r'\b(day before yesterday|yesterday|today)\b'), (m, t) {
      final back = switch (m.group(1)!) {
        'today' => 0,
        'yesterday' => 1,
        _ => 2,
      };
      final day = t.addDays(t.today, -back);
      final label = switch (back) {
        0 => 'Today',
        1 => 'Yesterday',
        _ => 'Two days ago',
      };
      return _TimeHit(t.range(day, t.addDays(day, 1)), label);
    }),
    // "recently", "lately"
    _TimeRule(RegExp(r'\b(recently|lately|the other day)\b'), (m, t) {
      return _TimeHit(t.range(t.addDays(t.today, -14), t.addDays(t.today, 1)), 'Recently');
    }),
  ];

  // ----------------------------------------------------------------- modality

  static final _modalityRules = <(RegExp, Modality)>[
    (
      RegExp(
        r'\b(?:voice (?:notes?|memos?|recordings?|messages?|clips?)|voice|voicemails?|'
        r'recordings?|audio(?: notes?| clips?)?|recorded)\b',
      ),
      Modality.audio,
    ),
    (
      RegExp(r'\b(?:screen ?shots?|images?|photos?|photographs?|pictures?|pics?)\b'),
      Modality.image,
    ),
    (RegExp(r'\b(?:links?|articles?|urls?|web ?pages?|bookmarks?)\b'), Modality.url),
    (RegExp(r'\b(?:text notes?|written notes?|typed notes?)\b'), Modality.text),
  ];

  Set<Modality> _extractModalities(_Scan scan) {
    final out = <Modality>{};
    for (final (re, modality) in _modalityRules) {
      for (final m in re.allMatches(scan.lower)) {
        if (scan.isFree(m.start, m.end)) {
          scan.mark(m.start, m.end);
          out.add(modality);
        }
      }
    }
    return out;
  }

  // ------------------------------------------------------------------- layout

  List<String> _extractLayout(_Scan scan) {
    final out = <String>[];
    for (final (re, phrase) in LayoutLexicon.phrases) {
      for (final m in re.allMatches(scan.lower)) {
        if (scan.isFree(m.start, m.end)) {
          scan.mark(m.start, m.end);
          if (!out.contains(phrase.label)) out.add(phrase.label);
        }
      }
    }
    return out;
  }

  // --------------------------------------------------------------------- mood

  static final _wordRe = RegExp('[a-z]+');

  Set<Vibe> _extractMoods(_Scan scan) {
    final out = <Vibe>{};
    for (final m in _wordRe.allMatches(scan.lower)) {
      final vibe = MoodSynonyms.vibeFor(m.group(0)!);
      if (vibe != null && scan.isFree(m.start, m.end)) {
        scan.mark(m.start, m.end);
        out.add(vibe);
      }
    }
    return out;
  }

  // ------------------------------------------------------------------ weather

  static final _weatherRules = <(RegExp, Set<WeatherCondition>, String)>[
    (
      RegExp(
        r'\b(?:(?:while|when|as|during) )?(?:it (?:was|is|were) )?(?:a |the )?'
        r'(?:raining|rainy|rained|rain|drizzling|drizzle)\b(?: day| weather)?',
      ),
      {WeatherCondition.rain, WeatherCondition.drizzle, WeatherCondition.thunderstorm},
      'Rainy',
    ),
    (
      RegExp(
        r'\b(?:(?:while|when|as|during) )?(?:it (?:was|is|were) )?(?:a |the )?'
        r'(?:sunny|clear skies|(?<=it (?:was|is|were) )clear)\b(?: day| weather)?',
      ),
      {WeatherCondition.clear},
      'Clear skies',
    ),
    (
      RegExp(
        r'\b(?:(?:while|when|as|during) )?(?:it (?:was|is|were) )?(?:a |the )?'
        r'(?:cloudy|overcast)\b(?: day| weather)?',
      ),
      {WeatherCondition.cloudy, WeatherCondition.partlyCloudy},
      'Cloudy',
    ),
    (
      RegExp(
        r'\b(?:(?:while|when|as|during) )?(?:it (?:was|is|were) )?(?:a |the )?'
        r'(?:snowing|snowy|snowed|snow)\b(?: day| weather)?',
      ),
      {WeatherCondition.snow},
      'Snow',
    ),
    (
      RegExp(
        r'\b(?:(?:while|when|as|during) )?(?:it (?:was|is|were) )?(?:a |the )?'
        r'(?:foggy|fog|misty)\b(?: day| weather)?',
      ),
      {WeatherCondition.fog},
      'Fog',
    ),
    (
      RegExp(
        r'\b(?:(?:while|when|as|during) )?(?:it (?:was|is|were) )?(?:a |the )?'
        r'(?:stormy|thunderstorm|thunder)\b(?: day| weather)?',
      ),
      {WeatherCondition.thunderstorm},
      'Stormy',
    ),
  ];

  _WeatherHit? _extractWeather(_Scan scan) {
    final conditions = <WeatherCondition>{};
    String? label;
    for (final (re, set, name) in _weatherRules) {
      for (final m in re.allMatches(scan.lower)) {
        if (!scan.isFree(m.start, m.end)) continue;
        scan.mark(m.start, m.end);
        conditions.addAll(set);
        label ??= name;
      }
    }
    return conditions.isEmpty ? null : _WeatherHit(conditions, label!);
  }

  // ------------------------------------------------------------------ dayparts

  static final _dayPartRe = RegExp(
    r'\b(?:(?:at|in the|on the|during the|on|in) )?'
    r'(late night|nighttime|night|evenings?|mornings?|afternoons?|weekends?)\b',
  );

  Set<DayPart> _extractDayParts(_Scan scan, DayPart? fromTime) {
    final out = <DayPart>{?fromTime};
    for (final m in _dayPartRe.allMatches(scan.lower)) {
      if (!scan.isFree(m.start, m.end)) continue;
      scan.mark(m.start, m.end);
      final word = m.group(1)!;
      out.add(switch (word) {
        'late night' || 'nighttime' || 'night' => DayPart.night,
        'evening' || 'evenings' => DayPart.evening,
        'morning' || 'mornings' => DayPart.morning,
        'afternoon' || 'afternoons' => DayPart.afternoon,
        _ => DayPart.weekend,
      });
    }
    return out;
  }

  // ------------------------------------------------------------------- people

  List<String> _extractPeople(_Scan scan) {
    final people = vocabulary.people;
    if (people.isEmpty) return const [];
    final firstNameCount = <String, int>{};
    for (final p in people) {
      final first = _firstName(p.name);
      if (first != null) firstNameCount[first] = (firstNameCount[first] ?? 0) + 1;
    }
    // Every spelling that names a person, longest first so "Maria Lopez" beats "Maria".
    final spellings = <(String, KnownPerson)>[];
    for (final p in people) {
      spellings.add((p.name.toLowerCase(), p));
      for (final a in p.aliases) {
        if (a.trim().isNotEmpty) spellings.add((a.trim().toLowerCase(), p));
      }
      final first = _firstName(p.name);
      if (first != null && first.length >= 3 && firstNameCount[first] == 1) {
        spellings.add((first, p));
      }
    }
    spellings.sort((a, b) => b.$1.length.compareTo(a.$1.length));

    final found = <String>[];
    for (final (spelling, person) in spellings) {
      final re = RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(spelling)}(?:\'s)?(?![\\p{L}\\p{N}])',
        unicode: true,
      );
      for (final m in re.allMatches(scan.lower)) {
        if (!scan.isFree(m.start, m.end)) continue;
        scan.mark(m.start, m.end);
        if (!found.contains(person.name)) found.add(person.name);
      }
    }
    return found;
  }

  static String? _firstName(String name) {
    final parts = name.toLowerCase().split(RegExp(r'\s+'));
    return parts.length > 1 && parts.first.length >= 3 ? parts.first : null;
  }

  // ------------------------------------------------------------------- places

  List<String> _extractPlaces(_Scan scan) {
    final spellings = [...vocabulary.places]..sort((a, b) => b.length.compareTo(a.length));
    final found = <String>[];
    for (final place in spellings) {
      final re = RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(place.toLowerCase())}(?![\\p{L}\\p{N}])',
        unicode: true,
      );
      for (final m in re.allMatches(scan.lower)) {
        if (!scan.isFree(m.start, m.end)) continue;
        scan.mark(m.start, m.end);
        if (!found.contains(place)) found.add(place);
      }
    }
    return found;
  }

  // -------------------------------------------------------------------- terms

  static final _termRe = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  List<String> _terms(_Scan scan) {
    final rest = scan.remainder();
    final out = <String>[];
    for (final m in _termRe.allMatches(rest)) {
      final word = m.group(0)!;
      if (word.length == 1 && int.tryParse(word) == null) continue;
      if (searchFillerWords.contains(word)) continue;
      if (!out.contains(word)) out.add(word);
    }
    return out;
  }
}

/// Which characters of the query a filter phrase already used.
class _Scan {
  _Scan(this.lower) : _used = List<bool>.filled(lower.length, false);

  final String lower;
  final List<bool> _used;

  bool isFree(int start, int end) {
    for (var i = start; i < end; i++) {
      if (_used[i]) return false;
    }
    return true;
  }

  void mark(int start, int end) {
    for (var i = start; i < end; i++) {
      _used[i] = true;
    }
  }

  /// Marks the span and returns [value], or null when it overlaps something already taken.
  T? takeSpan<T>(int start, int end, T value) {
    if (!isFree(start, end)) return null;
    mark(start, end);
    return value;
  }

  /// The query with every used character replaced by a space.
  String remainder() {
    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      buffer.write(_used[i] ? ' ' : lower[i]);
    }
    return buffer.toString();
  }
}

/// Local calendar helpers for one parse: the local date, and conversion back to instants.
class _Time {
  _Time(this.now, this.offset) : today = _localMidnight(now, offset);

  final DateTime now;
  final Duration offset;

  /// The local calendar date as a UTC-flagged midnight.
  final DateTime today;

  static DateTime _localMidnight(DateTime now, Duration offset) {
    final local = now.add(offset);
    return DateTime.utc(local.year, local.month, local.day);
  }

  DateTime addDays(DateTime day, int days) => DateTime.utc(day.year, day.month, day.day + days);

  /// Calendar months back or forward, clamping the day to the target month's length.
  DateTime addMonths(DateTime day, int months) {
    final index = day.year * 12 + (day.month - 1) + months;
    final year = index ~/ 12;
    final month = index % 12 + 1;
    final last = DateTime.utc(year, month + 1, 0).day;
    return DateTime.utc(year, month, day.day > last ? last : day.day);
  }

  /// `[from, to)` as UTC instants. Both arguments are local wall-clock readings.
  TimeRange range(DateTime from, DateTime to) =>
      TimeRange(from.subtract(offset), to.subtract(offset));
}

class _TimeHit {
  const _TimeHit(this.range, this.label, {this.extraDayPart});

  final TimeRange range;
  final String label;
  final DayPart? extraDayPart;
}

class _TimeRule {
  const _TimeRule(this.pattern, this.resolve);

  final RegExp pattern;
  final _TimeHit? Function(RegExpMatch match, _Time time) resolve;
}

class _WeatherHit {
  const _WeatherHit(this.conditions, this.label);

  final Set<WeatherCondition> conditions;
  final String label;
}
