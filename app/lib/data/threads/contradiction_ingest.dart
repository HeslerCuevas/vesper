import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_repository.dart';
import '../db/vesper_database.dart';

/// Turns the Oracle's contradictions into `contradiction` threads (spec 04, task 7.1,
/// Requirement 10.1).
///
/// The model proposes and the client decides: a contradiction is stored only when its confidence
/// is at least 0.7 and BOTH quoted spans really occur in the card they are said to come from
/// (see [ContradictionValidator]). Anything else is dropped, silently.
///
/// The thread's `sourceCardId` is the newer card, the one that carries the badge, and its quotes
/// are `sourceSpan` (in the newer card) and `targetSpan` (in the earlier one). The Oracle reads
/// the card being digested as the new side; when that card is in fact the older of the two (a
/// re-digestion, or a Brain Dump child), the roles are swapped so the badge still lands on the
/// newer card.
///
/// A contradiction the user already dismissed or resolved is never reopened by a later digestion.
class ContradictionIngest {
  ContradictionIngest(VesperDatabase db, CardRepository cards) : _db = db, _cards = cards;

  final VesperDatabase _db;
  final CardRepository _cards;

  /// Stores the valid contradictions of [oracle] for [card]. Returns the ids of the cards that
  /// now disagree with it.
  Future<List<String>> apply(MemoryCard card, OracleResult oracle) async {
    // One contradiction per earlier card: the most confident one.
    final best = <String, OracleContradiction>{};
    for (final c in oracle.contradictions) {
      if (c.targetCardId == card.id) continue;
      final had = best[c.targetCardId];
      if (had == null || c.confidence > had.confidence) best[c.targetCardId] = c;
    }

    final stored = <String>[];
    for (final MapEntry(key: otherId, value: c) in best.entries) {
      if (c.confidence.isNaN || c.confidence < ContradictionValidator.minConfidence) continue;
      final other = await _cards.get(otherId);
      if (other == null) continue;

      // Roles: the digested card is the new side unless the other one is strictly newer.
      final digestedIsNewer = !other.createdAt.isAfter(card.createdAt);
      final newer = digestedIsNewer ? card : other;
      final older = digestedIsNewer ? other : card;
      final asNewerOlder = digestedIsNewer
          ? c
          : OracleContradiction(
              targetCardId: older.id,
              confidence: c.confidence,
              newSpan: c.oldSpan,
              oldSpan: c.newSpan,
              explanation: c.explanation,
            );
      final quotes = ContradictionValidator.validate(
        source: newer,
        target: older,
        contradiction: asNewerOlder,
      );
      if (quotes == null) continue;

      final a = newer.id.compareTo(older.id) < 0 ? newer.id : older.id;
      final b = a == newer.id ? older.id : newer.id;
      final existing =
          await (_db.select(_db.threads)
                ..where((t) => t.aId.equals(a) & t.bId.equals(b) & t.type.equals('contradiction')))
              .getSingleOrNull();
      if (existing != null && existing.resolution != null) {
        stored.add(otherId);
        continue;
      }
      await _db
          .into(_db.threads)
          .insertOnConflictUpdate(
            ThreadsCompanion.insert(
              id: existing?.id ?? 'thread_contradiction_${a}_$b',
              aId: a,
              bId: b,
              sourceCardId: newer.id,
              type: 'contradiction',
              explanation: Value(c.explanation.trim()),
              confidence: c.confidence.clamp(0.0, 1.0),
              createdAt: existing?.createdAt ?? clock.now().toUtc(),
              quotes: Value(quotes.toJson()),
            ),
          );
      stored.add(otherId);
    }
    return stored;
  }
}
