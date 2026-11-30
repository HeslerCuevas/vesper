import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_mapper.dart';
import '../db/vesper_database.dart';

/// Connects a freshly digested card to the memories it belongs with (spec 04, task 6.2,
/// Requirement 8.1).
///
/// After [DigestApplier] writes a card, [weave] asks [ThreadPlanner] which other cards it links
/// to: cosine similarity of at least 0.78, or at least two shared named entities, or a pair the
/// Oracle proposed, best first. At most five `semantic_link` threads touch any one card, on
/// either end. The Oracle's explanation for a target is stored with its thread.
///
/// The `threads` table makes the rest impossible: `a_id < b_id`, UNIQUE `(a_id, b_id, type)`,
/// and a cascade from `cards`. Weaving twice for the same card gives the same threads.
class ThreadWeaver {
  ThreadWeaver(VesperDatabase db) : _db = db;

  final VesperDatabase _db;

  static const _type = 'semantic_link';

  /// Writes the threads of [card]. Run inside the transaction that stored the card. Returns the
  /// ids of the cards it is now linked to by threads it owns.
  Future<List<String>> weave(MemoryCard card, OracleResult oracle) async {
    final rows = await _db.select(_db.cards).get();
    if (!rows.any((r) => r.id == card.id)) return const [];
    final embeddings = {for (final e in await _db.select(_db.embeddings).get()) e.cardId: e};

    ThreadCandidate candidateOf(CardRow row) {
      final entities = CardMapper.fromRows(row, const []).entities;
      final labels = <String, String>{};
      for (final e in entities) {
        final key = ThreadPlanner.entityKey(e);
        if (key != null) labels.putIfAbsent(key, () => e.name.trim());
      }
      final stored = embeddings[row.id];
      return ThreadCandidate(
        id: row.id,
        createdAt: row.createdAt,
        embedding: stored == null
            ? null
            : Embedding(model: stored.model, dims: stored.dims, vector: stored.vector.toList()),
        entities: labels.keys.toSet(),
        entityLabels: labels,
      );
    }

    // This card's own earlier picks are replaced, so a re-digestion never piles up links.
    await (_db.delete(_db.threads)..where(
          (t) =>
              t.type.equals(_type) &
              t.sourceCardId.equals(card.id) &
              (t.aId.equals(card.id) | t.bId.equals(card.id)),
        ))
        .go();

    // What is left: threads other cards made to this one, and how full every card is.
    final all = await (_db.select(_db.threads)..where((t) => t.type.equals(_type))).get();
    final linkedToCard = <String>{};
    final fullness = <String, int>{};
    for (final t in all) {
      fullness[t.aId] = (fullness[t.aId] ?? 0) + 1;
      fullness[t.bId] = (fullness[t.bId] ?? 0) + 1;
      if (t.aId == card.id) linkedToCard.add(t.bId);
      if (t.bId == card.id) linkedToCard.add(t.aId);
    }

    final byId = {for (final r in rows) r.id: r};
    final source = candidateOf(byId[card.id]!);
    final others = [
      for (final r in rows)
        if (r.id != card.id &&
            !linkedToCard.contains(r.id) &&
            (fullness[r.id] ?? 0) < ThreadPlanner.maxLinks)
          candidateOf(r),
    ];
    final oracleSaid = {
      for (final t in oracle.threads)
        if (t.targetCardId != card.id) t.targetCardId: t.explanation,
    };

    final plan = ThreadPlanner.plan(
      source: source,
      others: others,
      oracle: oracleSaid,
      alreadyLinked: linkedToCard.length,
    );

    final now = clock.now().toUtc();
    for (final p in plan) {
      final a = card.id.compareTo(p.targetId) < 0 ? card.id : p.targetId;
      final b = a == card.id ? p.targetId : card.id;
      await _db
          .into(_db.threads)
          .insert(
            ThreadsCompanion.insert(
              id: 'thread_${_type}_${a}_$b',
              aId: a,
              bId: b,
              sourceCardId: card.id,
              type: _type,
              explanation: Value(p.explanation),
              confidence: p.confidence,
              createdAt: now,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    return [for (final p in plan) p.targetId];
  }
}
