import 'package:collection/collection.dart';

import '../color/color_query.dart';
import '../model/common.dart';

/// A half-open `[start, end)` range of UTC instants, applied to `createdAt`.
class TimeRange {
  const TimeRange(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool contains(DateTime instant) => !instant.isBefore(start) && instant.isBefore(end);

  @override
  bool operator ==(Object other) => other is TimeRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TimeRange($start, $end)';
}

/// A part of the day, read from the capture's local time and weekday.
enum DayPart { morning, afternoon, evening, night, weekend }

/// What a filter chip stands for.
enum FilterKind { time, modality, person, place, weather, dayPart, mood, color, layout }

/// One interpreted part of the query, shown as a removable chip (Requirement 2.5).
class QueryFilter {
  const QueryFilter({required this.kind, required this.key, required this.label});

  final FilterKind kind;

  /// Stable id used to remove the filter: `time:Last week`, `modality:audio`, `person:Carlos`...
  final String key;

  /// Plain text for the chip, such as `Voice notes` or `Carlos`.
  final String label;

  @override
  bool operator ==(Object other) =>
      other is QueryFilter && other.kind == kind && other.key == key && other.label == label;

  @override
  int get hashCode => Object.hash(kind, key, label);

  @override
  String toString() => 'QueryFilter($key)';
}

/// The structured reading of a search query (spec 04 design, "Query plan").
///
/// Hard filters (time, modality, people) every result must satisfy. Soft signals (mood,
/// color, layout, weather, day part, place) boost the ranking. [terms] are the words left
/// after every filter phrase and filler word was removed.
class QueryPlan {
  const QueryPlan({
    this.original = '',
    this.terms = const [],
    this.timeRange,
    this.timeLabel,
    this.modalities = const {},
    this.people = const [],
    this.places = const [],
    this.weather = const {},
    this.weatherLabel,
    this.dayParts = const {},
    this.moods = const {},
    this.colors = const [],
    this.layoutTags = const [],
    this.isQuestion = false,
    this.dismissed = const {},
  });

  /// An empty plan: no filters and no text.
  static const empty = QueryPlan();

  final String original;

  /// Words to search for, lower case, in reading order.
  final List<String> terms;
  final TimeRange? timeRange;
  final String? timeLabel;

  /// Hard: the card has at least one of these inputs.
  final Set<Modality> modalities;

  /// Hard: the card mentions each of these people (canonical names).
  final List<String> people;

  /// Soft: where the capture happened.
  final List<String> places;
  final Set<WeatherCondition> weather;
  final String? weatherLabel;
  final Set<DayPart> dayParts;
  final Set<Vibe> moods;
  final List<ColorTarget> colors;
  final List<String> layoutTags;
  final bool isQuestion;

  /// Filter keys the user removed. They stay removed while the plan is re-derived.
  final Set<String> dismissed;

  /// The free text, for display and for the embedding request.
  String get text => terms.join(' ');

  bool get hasText => terms.isNotEmpty;

  bool get hasHardFilters => timeRange != null || modalities.isNotEmpty || people.isNotEmpty;

  /// True when mood, color, layout, weather, day part or place narrow the ranking.
  bool get hasSoftSignals =>
      places.isNotEmpty ||
      weather.isNotEmpty ||
      dayParts.isNotEmpty ||
      moods.isNotEmpty ||
      colors.isNotEmpty ||
      layoutTags.isNotEmpty;

  /// Nothing to search for.
  bool get isEmpty => !hasText && !hasHardFilters && !hasSoftSignals;

  /// The interpreted filters in a fixed order, for the chip row.
  List<QueryFilter> get filters => [
    if (timeRange != null)
      QueryFilter(kind: FilterKind.time, key: 'time:$timeLabel', label: timeLabel ?? 'Time'),
    for (final m in modalities.sortedBy<num>((m) => m.index))
      QueryFilter(kind: FilterKind.modality, key: 'modality:${m.name}', label: modalityLabel(m)),
    for (final p in people) QueryFilter(kind: FilterKind.person, key: 'person:$p', label: p),
    for (final p in places) QueryFilter(kind: FilterKind.place, key: 'place:$p', label: p),
    if (weather.isNotEmpty)
      QueryFilter(
        kind: FilterKind.weather,
        key: 'weather:$weatherLabel',
        label: weatherLabel ?? 'Weather',
      ),
    for (final d in dayParts.sortedBy<num>((d) => d.index))
      QueryFilter(kind: FilterKind.dayPart, key: 'daypart:${d.name}', label: dayPartLabel(d)),
    for (final v in moods.sortedBy<num>((v) => v.index))
      QueryFilter(kind: FilterKind.mood, key: 'mood:${v.name}', label: moodLabel(v)),
    for (final c in colors)
      QueryFilter(kind: FilterKind.color, key: 'color:${c.label}', label: c.label),
    for (final l in layoutTags) QueryFilter(kind: FilterKind.layout, key: 'layout:$l', label: l),
  ];

  /// This plan without the filter [key]. The words that made it are not searched as text.
  QueryPlan without(String key) {
    return QueryPlan(
      original: original,
      terms: terms,
      timeRange: key == 'time:$timeLabel' ? null : timeRange,
      timeLabel: key == 'time:$timeLabel' ? null : timeLabel,
      modalities: {
        for (final m in modalities)
          if ('modality:${m.name}' != key) m,
      },
      people: [
        for (final p in people)
          if ('person:$p' != key) p,
      ],
      places: [
        for (final p in places)
          if ('place:$p' != key) p,
      ],
      weather: key == 'weather:$weatherLabel' ? const {} : weather,
      weatherLabel: key == 'weather:$weatherLabel' ? null : weatherLabel,
      dayParts: {
        for (final d in dayParts)
          if ('daypart:${d.name}' != key) d,
      },
      moods: {
        for (final v in moods)
          if ('mood:${v.name}' != key) v,
      },
      colors: [
        for (final c in colors)
          if ('color:${c.label}' != key) c,
      ],
      layoutTags: [
        for (final l in layoutTags)
          if ('layout:$l' != key) l,
      ],
      isQuestion: isQuestion,
      dismissed: {...dismissed, key},
    );
  }

  /// This plan with the filters in [keys] removed.
  QueryPlan withoutAll(Iterable<String> keys) => keys.fold(this, (plan, key) => plan.without(key));

  /// This plan plus vibe and color filters picked from the chip rows (Requirement 3.2 and 4.3).
  QueryPlan withExtras({Set<Vibe> moods = const {}, List<ColorTarget> colors = const []}) {
    if (moods.isEmpty && colors.isEmpty) return this;
    return QueryPlan(
      original: original,
      terms: terms,
      timeRange: timeRange,
      timeLabel: timeLabel,
      modalities: modalities,
      people: people,
      places: places,
      weather: weather,
      weatherLabel: weatherLabel,
      dayParts: dayParts,
      moods: {...this.moods, ...moods},
      colors:
          [
            ...this.colors,
            for (final c in colors)
              if (!this.colors.any((e) => e.label == c.label)) c,
          ].fold<List<ColorTarget>>(
            [],
            (all, c) => all.any((e) => e.label == c.label) ? all : [...all, c],
          ),
      layoutTags: layoutTags,
      isQuestion: isQuestion,
      dismissed: dismissed,
    );
  }

  static String modalityLabel(Modality m) => switch (m) {
    Modality.audio => 'Voice notes',
    Modality.image => 'Images',
    Modality.url => 'Links',
    Modality.text => 'Written notes',
    Modality.file => 'Files',
  };

  static String dayPartLabel(DayPart d) => switch (d) {
    DayPart.morning => 'Morning',
    DayPart.afternoon => 'Afternoon',
    DayPart.evening => 'Evening',
    DayPart.night => 'At night',
    DayPart.weekend => 'Weekend',
  };

  static String moodLabel(Vibe v) {
    final name = v.name;
    return name[0].toUpperCase() + name.substring(1);
  }
}
