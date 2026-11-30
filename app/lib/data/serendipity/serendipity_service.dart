import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_mapper.dart';
import '../db/vesper_database.dart';
import '../settings/settings_repository.dart';

/// The pairing of the day: one old memory and one recent one, and the sentence that joins them.
class SerendipityToday {
  const SerendipityToday({
    required this.threadId,
    required this.oldId,
    required this.recentId,
    required this.explanation,
  });

  /// The `serendipity` thread that records the pair.
  final String threadId;
  final String oldId;
  final String recentId;
  final String explanation;

  @override
  bool operator ==(Object other) =>
      other is SerendipityToday &&
      other.threadId == threadId &&
      other.oldId == oldId &&
      other.recentId == recentId &&
      other.explanation == explanation;

  @override
  int get hashCode => Object.hash(threadId, oldId, recentId, explanation);
}

/// Chooses, records and reads the Serendipity pairing (spec 04, task 10.2, Requirement 13).
///
/// Once per local day the first call to [ensureToday] draws a pair with `SerendipityPicker` and
/// writes it as a `serendipity` thread, noting the day in `settings.lastSerendipityDate`. The pair
/// of the day is the newest such thread made today, so it survives a restart. [shuffleAgain]
/// counts a shuffle, draws another pair at once and records that one too; a pair shown in the last
/// 30 days is never drawn again, because its thread is the record the picker reads.
class SerendipityService {
  SerendipityService(this._db, this._settings);

  final VesperDatabase _db;
  final SettingsRepository _settings;

  static const _type = 'serendipity';

  /// "2026-11-30", the local calendar day of [when].
  static String dayKey(DateTime when) {
    final local = when.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}';
  }

  /// Today's pair if there is one, without drawing a new one.
  Future<SerendipityToday?> today({required DateTime now}) async {
    final key = dayKey(now);
    final rows =
        await (_db.select(_db.threads)
              ..where((t) => t.type.equals(_type))
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt), (t) => OrderingTerm.desc(t.id)]))
            .get();
    for (final r in rows) {
      if (dayKey(r.createdAt) != key) continue;
      return SerendipityToday(
        threadId: r.id,
        oldId: _oldSide(r),
        recentId: r.sourceCardId,
        explanation: r.explanation,
      );
    }
    return null;
  }

  // The thread's source card is the recent memory (it is where the pair was found).
  String _oldSide(ThreadRow r) => r.sourceCardId == r.aId ? r.bId : r.aId;

  /// Today's pair, drawing one first when the day has none. Null when nothing qualifies yet.
  Future<SerendipityToday?> ensureToday({required DateTime now}) async {
    final known = await today(now: now);
    if (known != null) {
      await _noteDay(now);
      return known;
    }
    await _settings.setInt(_shuffleKey, 0);
    return _drawAndRecord(now, shuffle: 0);
  }

  /// A new pair at once ("Shuffle again"). Null when no other pair qualifies: the pair on show
  /// then stays.
  Future<SerendipityToday?> shuffleAgain({required DateTime now}) async {
    final count = ((await _settings.getInt(_shuffleKey)) ?? 0) + 1;
    await _settings.setInt(_shuffleKey, count);
    return _drawAndRecord(now, shuffle: count);
  }

  static const _shuffleKey = 'serendipity_shuffle_count';

  Future<void> _noteDay(DateTime now) =>
      _settings.set(SettingKeys.lastSerendipityDate, dayKey(now));

  Future<SerendipityToday?> _drawAndRecord(DateTime now, {required int shuffle}) async {
    final pair = await draw(now: now, shuffle: shuffle);
    if (pair == null) return null;
    final today = await _record(pair, now);
    await _noteDay(now);
    return today;
  }

  /// The pair for [shuffle] today, from the memories and threads as they are now.
  Future<SerendipityPair?> draw({required DateTime now, required int shuffle}) async {
    final rows = await _db.select(_db.cards).get();
    final vectors = {for (final e in await _db.select(_db.embeddings).get()) e.cardId: e};
    final threads = await _db.select(_db.threads).get();

    final candidates = <SerendipityCandidate>[];
    for (final row in rows) {
      final card = CardMapper.fromRows(row, const []);
      final labels = <String, String>{};
      for (final e in card.entities) {
        final key = ThreadPlanner.entityKey(e);
        if (key != null) labels.putIfAbsent(key, () => e.name.trim());
      }
      final stored = vectors[row.id];
      candidates.add(
        SerendipityCandidate(
          id: row.id,
          createdAt: row.createdAt,
          vector: stored?.vector.toList(),
          model: stored == null ? null : '${stored.model}/${stored.dims}',
          entities: labels.keys.toSet(),
          entityLabels: labels,
          topics: {for (final t in card.topicTags) t.toLowerCase().trim()}..remove(''),
        ),
      );
    }
    return SerendipityPicker.pick(
      candidates: candidates,
      now: now.toUtc(),
      dayKey: dayKey(now),
      shuffleCount: shuffle,
      past: [
        for (final t in threads)
          if (t.type == _type) PastPairing(t.aId, t.bId, t.createdAt),
      ],
      linked: {
        for (final t in threads)
          if (t.type != _type) SerendipityPicker.pairKey(t.aId, t.bId),
      },
    );
  }

  Future<SerendipityToday> _record(SerendipityPair pair, DateTime now) async {
    final a = pair.oldId.compareTo(pair.recentId) < 0 ? pair.oldId : pair.recentId;
    final b = a == pair.oldId ? pair.recentId : pair.oldId;
    final id = 'thread_${_type}_${a}_$b';
    final explanation = pair.templateExplanation;
    // The record is the pair's no-repeat window: a second pick of the same pair (after 30 days)
    // replaces the old thread so that the window starts again.
    await _db.transaction(() async {
      await (_db.delete(_db.threads)..where((t) => t.id.equals(id))).go();
      await _db
          .into(_db.threads)
          .insert(
            ThreadsCompanion.insert(
              id: id,
              aId: a,
              bId: b,
              sourceCardId: pair.recentId,
              type: _type,
              explanation: Value(explanation),
              confidence: (pair.cosine ?? 0.6).clamp(0.0, 1.0),
              createdAt: now.toUtc(),
            ),
          );
    });
    return SerendipityToday(
      threadId: id,
      oldId: pair.oldId,
      recentId: pair.recentId,
      explanation: explanation,
    );
  }
}
