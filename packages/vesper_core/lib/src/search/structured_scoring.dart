import '../color/palette_scoring.dart';
import '../model/common.dart';
import '../model/memory_card.dart';
import 'query_plan.dart';

/// Jaccard similarity of two layout tag sets, compared word by word so `pricing table`
/// and `table` overlap (spec 04 design, "Structured scoring").
abstract final class LayoutScoring {
  static final _word = RegExp('[a-z0-9]+');

  static Set<String> _tokens(Iterable<String> tags) => {
    for (final t in tags)
      for (final m in _word.allMatches(t.toLowerCase())) m.group(0)!,
  };

  /// `|A and B| / |A or B|`, in [0, 1]. Two empty sets score 0.
  static double jaccard(Iterable<String> query, Iterable<String> card) {
    final a = _tokens(query);
    final b = _tokens(card);
    if (a.isEmpty || b.isEmpty) return 0;
    final shared = a.intersection(b).length;
    return shared / (a.length + b.length - shared);
  }
}

/// Mood scoring: 1 for the primary vibe, 0.6 for a secondary tag.
abstract final class MoodScoring {
  static double score(Set<Vibe> query, MoodProfile? mood) {
    if (mood == null || query.isEmpty) return 0;
    if (query.contains(mood.primaryVibe)) return 1;
    return mood.tags.any(query.contains) ? 0.6 : 0;
  }
}

/// The part of the day a capture belongs to, from its local time and weekday.
abstract final class DayPartScoring {
  static bool matches(DayPart part, ContextStamp stamp) {
    if (part == DayPart.weekend) {
      return stamp.dayOfWeek == DayOfWeek.sat || stamp.dayOfWeek == DayOfWeek.sun;
    }
    final hour = int.tryParse(stamp.timeOfDay.split(':').first);
    if (hour == null) return false;
    return switch (part) {
      DayPart.morning => hour >= 5 && hour < 12,
      DayPart.afternoon => hour >= 12 && hour < 17,
      DayPart.evening => hour >= 17 && hour < 22,
      DayPart.night => hour >= 22 || hour < 5,
      DayPart.weekend => false,
    };
  }
}

/// The hard filters of a plan: time, kind and people. A result must satisfy every one.
abstract final class HardFilters {
  static bool accepts(MemoryCard card, QueryPlan plan) {
    final range = plan.timeRange;
    if (range != null && !range.contains(card.createdAt)) return false;
    if (plan.modalities.isNotEmpty && !plan.modalities.any(modalitiesOf(card).contains)) {
      return false;
    }
    for (final person in plan.people) {
      if (!mentions(card, person)) return false;
    }
    return true;
  }

  /// The kinds of input a card holds.
  static Set<Modality> modalitiesOf(MemoryCard card) => {
    ...card.modalities,
    for (final r in card.rawInputs) r.kind,
  };

  /// The cards of [cards] that pass every hard filter of [plan], newest first.
  static List<MemoryCard> filter(Iterable<MemoryCard> cards, QueryPlan plan) {
    final out = [
      for (final c in cards)
        if (accepts(c, plan)) c,
    ];
    out.sort(compareNewestFirst);
    return out;
  }

  static int compareNewestFirst(MemoryCard a, MemoryCard b) {
    final byTime = b.createdAt.compareTo(a.createdAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }

  /// Whether [card] names [person] (a full name, or its first name when it has two or
  /// more words) as a person entity or anywhere in its text.
  static bool mentions(MemoryCard card, String person) {
    final names = nameSpellings(person);
    final haystack = textOf(card).toLowerCase();
    for (final name in names) {
      final re = RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(name)}(?![\\p{L}\\p{N}])',
        unicode: true,
      );
      if (re.hasMatch(haystack)) return true;
    }
    return false;
  }

  /// The lower-case spellings a person may be written as.
  static List<String> nameSpellings(String person) {
    final full = person.trim().toLowerCase();
    final parts = full.split(RegExp(r'\s+'));
    return [full, if (parts.length > 1 && parts.first.length >= 3) parts.first];
  }

  /// Every searchable text of a card, joined: what a query is matched against.
  static String textOf(MemoryCard card) => [
    card.headline,
    card.summary,
    for (final r in card.rawInputs) ...[r.text, r.sourceUrl, r.fileName],
    card.visualDescription,
    card.ocrText,
    for (final s in card.transcriptSegments ?? const <TranscriptSegment>[]) s.text,
    for (final l in card.linkArchives ?? const <LinkArchive>[]) ...[
      l.title,
      l.snapshotText,
      ...l.bullets,
    ],
    ...card.topicTags,
    for (final e in card.entities) e.name,
  ].whereType<String>().join('\n');
}

/// One card with a structured score.
class ScoredCard {
  const ScoredCard(this.card, this.score);

  final MemoryCard card;
  final double score;
}

/// Mood, color, layout, weather, day-part and place scoring (spec 04 design).
abstract final class StructuredScorer {
  /// The mean of the plan's active soft signals for [card], each in [0, 1], so a card
  /// that satisfies every signal scores 1. A plan with no soft signals scores 0.
  static double score(QueryPlan plan, MemoryCard card) {
    final signals = <double>[];
    if (plan.moods.isNotEmpty) signals.add(MoodScoring.score(plan.moods, card.moodProfile));
    if (plan.colors.isNotEmpty) {
      var sum = 0.0;
      for (final c in plan.colors) {
        final s = PaletteScoring.scoreCard(c, card.visualMetadata);
        sum += s < PaletteScoring.minScore ? 0 : s;
      }
      signals.add(sum / plan.colors.length);
    }
    if (plan.layoutTags.isNotEmpty) {
      signals.add(
        LayoutScoring.jaccard(plan.layoutTags, card.visualMetadata?.layoutTags ?? const []),
      );
    }
    if (plan.weather.isNotEmpty) {
      final w = card.contextStamp.weatherCondition;
      signals.add(w != null && plan.weather.contains(w) ? 1 : 0);
    }
    if (plan.dayParts.isNotEmpty) {
      signals.add(plan.dayParts.any((d) => DayPartScoring.matches(d, card.contextStamp)) ? 1 : 0);
    }
    if (plan.places.isNotEmpty) signals.add(_placeScore(plan.places, card));
    if (signals.isEmpty) return 0;
    return signals.reduce((a, b) => a + b) / signals.length;
  }

  static double _placeScore(List<String> places, MemoryCard card) {
    final wanted = {for (final p in places) p.toLowerCase()};
    final at = card.contextStamp.locationName?.toLowerCase();
    if (at != null && wanted.contains(at)) return 1;
    for (final e in card.entities) {
      if (e.type == EntityType.place && wanted.contains(e.name.toLowerCase())) return 1;
    }
    return 0;
  }

  /// The cards that pass the hard filters and score above 0, best first (ties: newest, then id).
  static List<ScoredCard> rank(QueryPlan plan, Iterable<MemoryCard> cards) {
    if (!plan.hasSoftSignals) return const [];
    final scored = <ScoredCard>[
      for (final c in cards)
        if (HardFilters.accepts(c, plan))
          if (score(plan, c) case final s when s > 0) ScoredCard(c, s),
    ];
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : HardFilters.compareNewestFirst(a.card, b.card);
    });
    return scored;
  }
}
