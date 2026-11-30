import 'dart:math' as math;

import '../search/hash_embedding.dart';

/// What the Serendipity picker needs to know about one memory.
class SerendipityCandidate {
  const SerendipityCandidate({
    required this.id,
    required this.createdAt,
    this.vector,
    this.model,
    this.entities = const {},
    this.entityLabels = const {},
    this.topics = const {},
  });

  final String id;
  final DateTime createdAt;

  /// The card embedding and the model that made it. Vectors are only compared inside one model
  /// and one size.
  final List<double>? vector;
  final String? model;

  /// Comparable names of the named entities (see `ThreadPlanner.entityKey`).
  final Set<String> entities;

  /// A readable name for each key in [entities].
  final Map<String, String> entityLabels;

  /// Lower-cased topic tags.
  final Set<String> topics;
}

/// A pairing shown on an earlier day, for the no-repeat window.
class PastPairing {
  const PastPairing(this.a, this.b, this.at);

  final String a;
  final String b;
  final DateTime at;
}

/// Why two memories were paired.
enum SerendipityBasis {
  /// Their embeddings are alike, but not alike enough to be linked already.
  similarity,

  /// They mention the same thing, and are otherwise about different topics.
  sharedEntity,
}

/// One old memory and one recent one that share a non-obvious connection.
class SerendipityPair {
  const SerendipityPair({
    required this.oldId,
    required this.recentId,
    required this.basis,
    required this.gap,
    this.cosine,
    this.sharedEntity,
  });

  final String oldId;
  final String recentId;
  final SerendipityBasis basis;

  /// How far apart the two were kept.
  final Duration gap;
  final double? cosine;

  /// A readable name of the shared entity, for [SerendipityBasis.sharedEntity].
  final String? sharedEntity;

  /// The unordered key of the pair.
  String get key => SerendipityPicker.pairKey(oldId, recentId);

  /// The one-sentence explanation when neither the Oracle nor the backend wrote one:
  /// "Both mention Carlos, 3 months apart."
  String get templateExplanation {
    final apart = SerendipityPicker.describeGap(gap);
    return switch (basis) {
      SerendipityBasis.sharedEntity => 'Both mention $sharedEntity, $apart apart.',
      SerendipityBasis.similarity => 'These two echo each other, $apart apart.',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is SerendipityPair &&
      other.oldId == oldId &&
      other.recentId == recentId &&
      other.basis == basis;

  @override
  int get hashCode => Object.hash(oldId, recentId, basis);
}

/// The Serendipity Daily Shuffle (spec 04, task 10.1, Requirement 13): one forgotten memory paired
/// with one recent one.
///
/// A pair is an old memory (kept more than [oldAfter] ago) and a recent one (kept less than
/// [recentWithin] ago) that are connected in a way nobody has pointed out yet: their embeddings
/// have cosine similarity from [bandMin] up to, not including, [bandMax] (from [bandMax] up they
/// are linked already), or they share a named entity while sharing no topic. A pair shown in the
/// last [noRepeat] is never offered again.
///
/// The pick is deterministic: it depends only on the candidates, the day key
/// ("2026-11-30") and the shuffle count, and not on the order of the list. "Shuffle again" adds one
/// to the count.
abstract final class SerendipityPicker {
  static const oldAfter = Duration(days: 21);
  static const recentWithin = Duration(days: 7);
  static const bandMin = 0.55;
  static const bandMax = 0.78;
  static const noRepeat = Duration(days: 30);

  /// The unordered key of two card ids.
  static String pairKey(String a, String b) => a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  /// The seed text of a draw: the local day and how many times it was shuffled.
  static String seedKey(String dayKey, int shuffleCount) => '$dayKey|$shuffleCount';

  /// "3 weeks", "3 months", "2 years": a gap in words a person would use.
  static String describeGap(Duration gap) {
    final days = gap.inDays;
    String count(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';
    if (days < 14) return count(math.max(1, days), 'day');
    if (days < 60) return count((days / 7).round(), 'week');
    if (days < 730) return count((days / 30).round(), 'month');
    return count((days / 365).round(), 'year');
  }

  /// Every pair that qualifies at [now], in a stable order (by the two ids).
  static List<SerendipityPair> eligible({
    required Iterable<SerendipityCandidate> candidates,
    required DateTime now,
    Iterable<PastPairing> past = const [],
    Set<String> linked = const {},
  }) {
    final sorted = [...candidates]..sort((a, b) => a.id.compareTo(b.id));
    final old = <SerendipityCandidate>[];
    final recent = <SerendipityCandidate>[];
    for (final c in sorted) {
      final age = now.difference(c.createdAt);
      if (age > oldAfter) {
        old.add(c);
      } else if (!age.isNegative && age < recentWithin) {
        recent.add(c);
      }
    }
    final blocked = <String>{
      for (final p in past)
        if (now.difference(p.at) < noRepeat) pairKey(p.a, p.b),
      ...linked,
    };

    final out = <SerendipityPair>[];
    for (final o in old) {
      for (final r in recent) {
        if (o.id == r.id || blocked.contains(pairKey(o.id, r.id))) continue;
        final pair = _connect(o, r);
        if (pair != null) out.add(pair);
      }
    }
    out.sort((a, b) {
      final byKey = a.key.compareTo(b.key);
      return byKey != 0 ? byKey : a.basis.index.compareTo(b.basis.index);
    });
    return out;
  }

  static SerendipityPair? _connect(SerendipityCandidate old, SerendipityCandidate recent) {
    final gap = recent.createdAt.difference(old.createdAt);
    final a = old.vector;
    final b = recent.vector;
    if (a != null &&
        b != null &&
        a.isNotEmpty &&
        a.length == b.length &&
        old.model == recent.model) {
      final cosine = HashEmbedding.cosine(a, b);
      if (cosine >= bandMin && cosine < bandMax) {
        return SerendipityPair(
          oldId: old.id,
          recentId: recent.id,
          basis: SerendipityBasis.similarity,
          gap: gap,
          cosine: cosine,
        );
      }
    }
    if (old.topics.intersection(recent.topics).isEmpty) {
      final shared = [
        for (final key in old.entities)
          if (recent.entities.contains(key)) key,
      ]..sort();
      if (shared.isNotEmpty) {
        final key = shared.first;
        return SerendipityPair(
          oldId: old.id,
          recentId: recent.id,
          basis: SerendipityBasis.sharedEntity,
          gap: gap,
          sharedEntity: recent.entityLabels[key] ?? old.entityLabels[key] ?? key,
        );
      }
    }
    return null;
  }

  /// The pairing for [dayKey] and [shuffleCount], or null when nothing qualifies.
  static SerendipityPair? pick({
    required Iterable<SerendipityCandidate> candidates,
    required DateTime now,
    required String dayKey,
    int shuffleCount = 0,
    Iterable<PastPairing> past = const [],
    Set<String> linked = const {},
  }) {
    final pairs = eligible(candidates: candidates, now: now, past: past, linked: linked);
    if (pairs.isEmpty) return null;
    final random = math.Random(_hash(seedKey(dayKey, shuffleCount)));
    return pairs[random.nextInt(pairs.length)];
  }

  /// A stable 31-bit hash of [text] (FNV-1a), so the seed does not depend on the platform.
  static int _hash(String text) {
    var h = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return h;
  }
}
