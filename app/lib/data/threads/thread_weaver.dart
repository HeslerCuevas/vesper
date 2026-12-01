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
/// [importThread] adds a thread somebody else found (the Seance Crew's insights file) under the
/// same rules.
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

  /// Adds [thread], a `semantic_link` or `serendipity` found elsewhere (spec 06, task 3.2),
  /// without touching any thread that exists. It follows the rules of [weave]: one thread per
  /// unordered pair and type, no self-links, both cards must exist, and a card holds at most
  /// [ThreadPlanner.maxLinks] semantic links. The thread keeps its own time and words.
  ///
  /// Contradictions go through `ContradictionIngest`, which checks their quotes.
  Future<ThreadImport> importThread(MemoryThread thread) {
    final type = switch (thread.relationshipType) {
      RelationshipType.semanticLink => _type,
      RelationshipType.serendipity => 'serendipity',
      RelationshipType.contradiction => throw ArgumentError.value(
        thread,
        'thread',
        'contradictions are imported by ContradictionIngest',
      ),
    };
    final source = thread.sourceCardId;
    final target = thread.targetCardId;
    if (source == target) return Future.value(ThreadImport.invalid);
    final a = source.compareTo(target) < 0 ? source : target;
    final b = a == source ? target : source;
    return _db.transaction(() async {
      final cards =
          await (_db.selectOnly(_db.cards)
                ..addColumns([_db.cards.id])
                ..where(_db.cards.id.isIn([a, b])))
              .get();
      if (cards.length != 2) return ThreadImport.invalid;
      final same = await (_db.select(
        _db.threads,
      )..where((t) => t.aId.equals(a) & t.bId.equals(b) & t.type.equals(type))).getSingleOrNull();
      if (same != null) return ThreadImport.duplicate;
      if (type == _type) {
        for (final id in [a, b]) {
          final held = await (_db.select(
            _db.threads,
          )..where((t) => t.type.equals(_type) & (t.aId.equals(id) | t.bId.equals(id)))).get();
          if (held.length >= ThreadPlanner.maxLinks) return ThreadImport.full;
        }
      }
      await _db
          .into(_db.threads)
          .insert(
            ThreadsCompanion.insert(
              id: 'thread_${type}_${a}_$b',
              aId: a,
              bId: b,
              sourceCardId: source,
              type: type,
              explanation: Value(thread.explanation),
              confidence: thread.confidenceScore.clamp(0.0, 1.0),
              createdAt: thread.createdAt.toUtc(),
            ),
          );
      return ThreadImport.added;
    });
  }
}

/// What [ThreadWeaver.importThread] did with a thread.
enum ThreadImport {
  /// Stored.
  added,

  /// The pair already has a thread of this type: nothing changed.
  duplicate,

  /// One of the cards already holds the most semantic links it may.
  full,

  /// A self-link, or a card the vault does not have.
  invalid,
}
