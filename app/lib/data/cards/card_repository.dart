import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';
import '../digest/outbox_repository.dart';
import '../media/media_store.dart';
import 'capture_draft.dart';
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

  /// The optimistic capture transaction (spec 02 task 3.1, Requirement 2.1).
  ///
  /// In ONE transaction: the raw inputs (media is already in the [MediaStore]), the
  /// Scribe's provisional fields (fallback headline, tags, the time-only stamp, any
  /// stated expiry, to-dos with `origin = scribe`), the card with
  /// `digestionStatus = divining`, its search document and the outbox job. It never
  /// waits for the network: the card is on screen as soon as this returns.
  ///
  /// [expiresAt] sets the card's Smart Expiry (the Séance Demo Controls use it); without it the
  /// Scribe's own reading of the text decides.
  Future<MemoryCard> insertCapture(
    CaptureDraft draft, {
    DateTime? now,
    Duration? utcOffset,
    String? timezone,
    String? id,
    DateTime? expiresAt,
  }) async {
    final moment = (now ?? clock.now());
    final offset = utcOffset ?? moment.timeZoneOffset;
    final createdAt = moment.toUtc();
    final cardId = id ?? CaptureIds.newCardId(createdAt);

    final text = draft.text.trim();
    final scribe = Scribe.run(text, capturedAt: createdAt, utcOffset: offset, timezone: timezone);
    final rawInputs = _rawInputs(cardId, text, scribe.urls, draft.attachments);
    if (rawInputs.isEmpty) throw ArgumentError('A capture needs text or an attachment.');

    final modalities = <Modality>[for (final kind in rawInputs.map((r) => r.kind).toSet()) kind];
    final card = MemoryCard(
      id: cardId,
      createdAt: createdAt,
      lastInteractedAt: createdAt,
      rawInputs: rawInputs,
      modalities: modalities,
      digestion: Digestion(status: DigestionStatus.divining, updatedAt: createdAt),
      headline: scribe.headline.isEmpty ? null : scribe.headline,
      contextStamp: scribe.contextStamp,
      topicTags: scribe.tags,
      expiresAt: expiresAt?.toUtc() ?? scribe.expiry?.expiresAt,
    );

    await _db.transaction(() async {
      await upsert(card);
      for (final (index, todo) in scribe.todos.indexed) {
        await _db
            .into(_db.actionItems)
            .insert(
              ActionItemsCompanion.insert(
                id: '${cardId}_a$index',
                sourceCardId: cardId,
                title: todo.title,
                contextSnippet: Value(todo.sourceSpan.slice(text).trim()),
                dueDate: Value(todo.dueDate),
                dueGranularity: Value(todo.dueGranularity?.name),
                status: ActionStatus.open.name,
                origin: ActionOrigin.scribe.name,
                appliedCommandIds: const [],
                createdAt: createdAt,
                updatedAt: createdAt,
              ),
            );
      }
      await _db
          .into(_db.outboxJobs)
          .insert(
            OutboxJobsCompanion.insert(
              id: 'job_$cardId',
              cardId: cardId,
              contentHash: contentHash(rawInputs),
              steps: _stepsFor(modalities),
              nextAt: createdAt,
              createdAt: createdAt,
            ),
          );
      if (draft.brainDump && modalities.contains(Modality.audio)) {
        await OutboxRepository(_db).markBrainDump(cardId);
      }
    });
    return card;
  }

  /// Raw inputs in the order they were given: the text (or, when the text is only
  /// links, one `url` input per link), then each attachment.
  static List<RawInput> _rawInputs(
    String cardId,
    String text,
    List<ExtractedUrl> urls,
    List<CaptureAttachment> attachments,
  ) {
    final inputs = <RawInput>[];
    RawInput next(
      Modality kind, {
      String? text,
      String? mediaId,
      String? mime,
      double? durationSec,
      String? sourceUrl,
      String? fileName,
    }) => RawInput(
      id: '${cardId}_r${inputs.length}',
      kind: kind,
      order: inputs.length,
      text: text,
      mediaId: mediaId,
      mime: mime,
      durationSec: durationSec,
      sourceUrl: sourceUrl,
      fileName: fileName,
    );

    if (text.isNotEmpty) {
      var rest = text;
      for (final u in urls.reversed) {
        rest = rest.replaceRange(u.span.start, u.span.end, '');
      }
      final onlyLinks = urls.isNotEmpty && rest.trim().isEmpty;
      if (onlyLinks) {
        for (final u in urls) {
          inputs.add(next(Modality.url, sourceUrl: u.url));
        }
      } else {
        inputs.add(
          next(Modality.text, text: text.length > 50000 ? text.substring(0, 50000) : text),
        );
      }
    }
    for (final a in attachments) {
      inputs.add(
        next(
          a.kind,
          mediaId: a.media.id,
          mime: MediaMime.normalize(a.media.mime),
          durationSec: a.kind == Modality.audio
              ? (a.durationSec ?? 0.1).clamp(0.1, 600.0).toDouble()
              : null,
          fileName: a.fileName.length > 255 ? a.fileName.substring(0, 255) : a.fileName,
        ),
      );
    }
    return inputs;
  }

  /// The idempotency key's second half (`cardId + contentHash`, Requirement 7.5): the
  /// same inputs always hash the same.
  static String contentHash(List<RawInput> inputs) {
    final canonical = [
      for (final r in inputs)
        '${r.kind.name}|${r.text ?? ''}|${r.sourceUrl ?? ''}|${r.mediaId ?? ''}',
    ].join('\n');
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  static List<String> _stepsFor(List<Modality> modalities) => [
    for (final step in stepsFor(modalities)) step.name,
  ];

  /// The crew steps a capture of [modalities] runs.
  static List<DigestStep> stepsFor(List<Modality> modalities) => [
    DigestStep.archivist,
    if (modalities.contains(Modality.image)) DigestStep.seer,
    if (modalities.contains(Modality.audio)) DigestStep.medium,
    DigestStep.chronomancer,
    DigestStep.oracle,
    DigestStep.embed,
  ];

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

  /// Adds place, weather and temperature to a card's stamp (spec 02 task 7.1). Only
  /// adds: the time-only fields stay, a known timezone is kept, and no coordinates are
  /// ever written. Does nothing when the card is gone.
  Future<void> patchContextStamp(
    String id, {
    String? locationName,
    WeatherCondition? weatherCondition,
    double? tempC,
    String? timezone,
  }) => _db.transaction(() async {
    final card = await get(id);
    if (card == null) return;
    final old = card.contextStamp;
    final stamp = old.copyWith(
      locationName: locationName ?? old.locationName,
      weatherCondition: weatherCondition ?? old.weatherCondition,
      tempC: tempC ?? old.tempC,
      timezone: old.timezone ?? timezone,
    );
    if (stamp == old) return;
    await (_db.update(_db.cards)..where((c) => c.id.equals(id))).write(
      CardsCompanion(
        contextStamp: Value(jsonDecode(jsonEncode(stamp.toJson())) as Map<String, Object?>),
      ),
    );
    await _writeFts(card.copyWith(contextStamp: stamp));
  });

  Future<MemoryCard?> get(String id) async {
    final row = await (_db.select(_db.cards)..where((c) => c.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final raws = await (_db.select(_db.rawInputs)..where((r) => r.cardId.equals(id))).get();
    return CardMapper.fromRows(row, raws);
  }

  /// Runs [action] in one database transaction (nested calls join it). The digest
  /// applier uses this so a card, its action items and its Brain Dump children land
  /// together or not at all.
  Future<T> transaction<T>(Future<T> Function() action) => _db.transaction(action);

  /// Writes everything *derived* about [card] and leaves its raw inputs alone (GR-04):
  /// the card row, its search document and, when it has one, its embedding. Unlike
  /// [upsert] it never deletes or rewrites `raw_inputs`, so a digestion can never touch
  /// the originals. Does nothing when the card no longer exists.
  Future<void> writeDerived(MemoryCard card) => _db.transaction(() async {
    final updated = await (_db.update(
      _db.cards,
    )..where((c) => c.id.equals(card.id))).write(CardMapper.toCompanion(card));
    if (updated == 0) return;
    await _writeFts(card);
    final embedding = card.embedding;
    if (embedding != null) await saveEmbedding(card.id, embedding);
  });

  /// Stores (or replaces) a card's embedding.
  Future<void> saveEmbedding(String cardId, Embedding embedding) => _db
      .into(_db.embeddings)
      .insertOnConflictUpdate(
        EmbeddingsCompanion.insert(
          cardId: cardId,
          model: embedding.model,
          dims: embedding.dims,
          vector: Float32List.fromList(embedding.vector),
        ),
      );

  /// The up-to-[limit] stored cards nearest to [query] by cosine similarity, closest
  /// first (spec 02 task 6.3: the Oracle's neighbors). Only vectors from the same model
  /// and size are comparable, so a hash-embedding seed card never competes with a Titan
  /// vector. A card with no positive similarity is not a neighbor.
  Future<List<NeighborSummary>> nearestNeighbors(
    Embedding query, {
    required String excludeId,
    int limit = 5,
  }) async {
    final rows =
        await (_db.select(_db.embeddings)..where(
              (e) =>
                  e.model.equals(query.model) &
                  e.dims.equals(query.dims) &
                  e.cardId.equals(excludeId).not(),
            ))
            .get();
    final scored = <({String id, double score})>[
      for (final row in rows)
        (id: row.cardId, score: HashEmbedding.cosine(query.vector, row.vector.toList())),
    ].where((s) => s.score > 0).toList()..sort((a, b) => b.score.compareTo(a.score));

    final neighbors = <NeighborSummary>[];
    for (final hit in scored.take(limit)) {
      final card = await get(hit.id);
      if (card == null) continue;
      neighbors.add(_neighborOf(card));
    }
    return neighbors;
  }

  static NeighborSummary _neighborOf(MemoryCard card) {
    String clamp(String s, int max) => s.length <= max ? s : s.substring(0, max);
    final firstText = card.rawInputs.map((r) => r.text).whereType<String>().firstOrNull?.trim();
    final headline = (card.headline?.trim().isNotEmpty ?? false)
        ? card.headline!.trim()
        : (firstText != null && firstText.isNotEmpty ? firstText : 'Untitled');
    return NeighborSummary(
      id: card.id,
      headline: clamp(headline, 200),
      summary: card.summary == null ? null : clamp(card.summary!, 1000),
      createdAt: card.createdAt,
      entities: card.entities.isEmpty
          ? null
          : [
              for (final e in card.entities.take(20))
                Entity(
                  type: e.type,
                  name: clamp(e.name, 200),
                  value: e.value == null ? null : clamp(e.value!, 200),
                ),
            ],
    );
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

  /// The cards whose expiry is at or before [at], soonest first (ties by id): what the
  /// `ExpirySweeper` dissolves. Reads only; deleting stays with [deleteExpiredCard].
  Future<List<({String id, DateTime expiresAt})>> expiredAsOf(DateTime at) async {
    final rows = await _db
        .customSelect(
          'SELECT id, expires_at FROM cards WHERE expires_at IS NOT NULL AND expires_at <= ? '
          'ORDER BY expires_at, id',
          variables: [Variable.withInt(at.toUtc().microsecondsSinceEpoch)],
          readsFrom: {_db.cards},
        )
        .get();
    return [
      for (final row in rows)
        (
          id: row.read<String>('id'),
          expiresAt: DateTime.fromMicrosecondsSinceEpoch(row.read<int>('expires_at'), isUtc: true),
        ),
    ];
  }

  /// The soonest expiry strictly after [now], or null when no card is waiting. The sweeper
  /// sleeps until then.
  Future<DateTime?> nextExpiryAfter(DateTime now) async {
    final row = await _db
        .customSelect(
          'SELECT MIN(expires_at) AS next FROM cards WHERE expires_at > ?',
          variables: [Variable.withInt(now.toUtc().microsecondsSinceEpoch)],
          readsFrom: {_db.cards},
        )
        .getSingle();
    final micros = row.read<int?>('next');
    return micros == null ? null : DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true);
  }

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
