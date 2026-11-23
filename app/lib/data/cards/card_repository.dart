import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';
import '../media/media_store.dart';
import 'card_mapper.dart';

/// Thrown when anything tries to delete a card without an explicit expiry (GR-03).
class PermanentCardDeletionError extends StateError {
  PermanentCardDeletionError(String id)
    : super('Card "$id" is permanent (expiresAt == null) and can never be deleted.');
}

/// Thrown when a card with an expiry is deleted before `expiresAt`.
class CardNotExpiredError extends StateError {
  CardNotExpiredError(String id, DateTime expiresAt, DateTime now)
    : super('Card "$id" expires at $expiresAt; refusing to delete at $now.');
}

/// Reads and writes Index Cards. Widgets never touch the database directly.
///
/// **The only code path that deletes a card is [deleteExpiredCard]**, and it
/// refuses permanent and not-yet-expired cards (spec 01 Requirement 3.5). A test
/// scans `lib/` to keep it that way.
class CardRepository {
  CardRepository(this._db, this._media);

  final VesperDatabase _db;
  final MediaStore _media;

  /// Inserts or replaces a card with its raw inputs, search document and
  /// (optional) embedding in one transaction.
  Future<void> upsert(MemoryCard card) => _db.transaction(() async {
    await _db.into(_db.cards).insertOnConflictUpdate(CardMapper.toCompanion(card));
    await (_db.delete(_db.rawInputs)..where((r) => r.cardId.equals(card.id))).go();
    await _db.batch((b) => b.insertAll(_db.rawInputs, CardMapper.rawInputCompanions(card)));
    await _writeFts(card);
    final embedding = card.embedding;
    if (embedding != null) {
      await _db
          .into(_db.embeddings)
          .insertOnConflictUpdate(
            EmbeddingsCompanion.insert(
              cardId: card.id,
              model: embedding.model,
              dims: embedding.dims,
              vector: Float32List.fromList(embedding.vector),
            ),
          );
    }
  });

  Future<void> _writeFts(MemoryCard card) async {
    await _db.customStatement('DELETE FROM cards_fts WHERE card_id = ?', [card.id]);
    final doc = CardMapper.ftsDocument(card);
    await _db.customInsert(
      'INSERT INTO cards_fts (card_id, headline, body, transcript, ocr, snapshot, tags, '
      'entities, stamp) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      variables: [
        Variable.withString(card.id),
        for (final key in const [
          'headline',
          'body',
          'transcript',
          'ocr',
          'snapshot',
          'tags',
          'entities',
          'stamp',
        ])
          Variable.withString(doc[key]!),
      ],
    );
  }

  Future<MemoryCard?> get(String id) async {
    final row = await (_db.select(_db.cards)..where((c) => c.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final raws = await (_db.select(_db.rawInputs)..where((r) => r.cardId.equals(id))).get();
    return CardMapper.fromRows(row, raws);
  }

  Future<int> count() async {
    final c = _db.cards.id.count();
    return (await (_db.selectOnly(_db.cards)..addColumns([c])).getSingle()).read(c)!;
  }

  /// Every card, newest first, re-emitted whenever a card or raw input changes.
  Stream<List<MemoryCard>> watchAll() => _db
      .customSelect('SELECT 1', readsFrom: {_db.cards, _db.rawInputs})
      .watch()
      .asyncMap((_) => _loadAll());

  Stream<MemoryCard?> watch(String id) => _db
      .customSelect('SELECT 1', readsFrom: {_db.cards, _db.rawInputs})
      .watch()
      .asyncMap((_) => get(id))
      .distinct();

  Future<List<MemoryCard>> _loadAll() async {
    final rows = await (_db.select(
      _db.cards,
    )..orderBy([(c) => OrderingTerm.desc(c.createdAt), (c) => OrderingTerm.asc(c.id)])).get();
    final raws = groupBy(await _db.select(_db.rawInputs).get(), (RawInputRow r) => r.cardId);
    return [for (final row in rows) CardMapper.fromRows(row, raws[row.id] ?? const [])];
  }

  Future<Embedding?> embeddingFor(String cardId) async {
    final row = await (_db.select(
      _db.embeddings,
    )..where((e) => e.cardId.equals(cardId))).getSingleOrNull();
    return row == null
        ? null
        : Embedding(model: row.model, dims: row.dims, vector: row.vector.toList());
  }

  /// Marks a card as just interacted with, which resets its decay (Requirement 7.7).
  Future<void> touch(String id, {DateTime? now}) =>
      (_db.update(_db.cards)..where((c) => c.id.equals(id))).write(
        CardsCompanion(lastInteractedAt: Value((now ?? clock.now()).toUtc())),
      );

  Future<void> setPinned(String id, {required bool pinned, DateTime? now}) =>
      (_db.update(_db.cards)..where((c) => c.id.equals(id))).write(
        CardsCompanion(
          isPinned: Value(pinned),
          lastInteractedAt: Value((now ?? clock.now()).toUtc()),
        ),
      );

  /// Sets or clears (with `null`) a card's Smart Expiry. Only explicit user or
  /// digestion intent may call this.
  Future<void> setExpiry(String id, DateTime? expiresAt) => (_db.update(
    _db.cards,
  )..where((c) => c.id.equals(id))).write(CardsCompanion(expiresAt: Value(expiresAt?.toUtc())));

  /// THE single card-deletion path (GR-03). Deletes an expired card together with
  /// its raw inputs, threads, embedding, action items, micro-steps, notifications,
  /// dossier mentions (all via ON DELETE CASCADE), its search document and any
  /// media nothing else references.
  ///
  /// Returns false when the card no longer exists (idempotent), and throws
  /// [PermanentCardDeletionError] or [CardNotExpiredError] otherwise.
  Future<bool> deleteExpiredCard(String id, DateTime now) async {
    final deleted = await _db.transaction(() async {
      final row = await (_db.select(_db.cards)..where((c) => c.id.equals(id))).getSingleOrNull();
      if (row == null) return false;
      final card = CardMapper.fromRows(row, const []);
      if (ExpiryPolicy.isPermanent(card)) throw PermanentCardDeletionError(id);
      if (!ExpiryPolicy.dueForDissolve(card, now: now)) {
        throw CardNotExpiredError(id, card.expiresAt!, now);
      }
      await _db.customStatement('DELETE FROM cards_fts WHERE card_id = ?', [id]);
      await (_db.delete(_db.cards)..where((c) => c.id.equals(id))).go();
      return true;
    });
    if (deleted) await _media.deleteOrphans();
    return deleted;
  }
}
