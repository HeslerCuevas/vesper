import 'package:drift/drift.dart';

import 'converters.dart';

// Schema v1 (spec 01 design §Storage). Queried fields are real columns; value
// objects that are always read whole live in validated JSON columns. Every
// dependent row references its card with ON DELETE CASCADE, so the single guarded
// deletion path (CardRepository.deleteExpiredCard) removes everything at once.

@DataClassName('CardRow')
class Cards extends Table {
  TextColumn get id => text()();
  IntColumn get createdAt => integer().map(const UtcMicrosConverter())();
  IntColumn get lastInteractedAt => integer().map(const UtcMicrosConverter())();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();

  /// Smart Expiry. NULL = permanent; such a row can never be deleted (GR-03).
  IntColumn get expiresAt => integer().map(const UtcMicrosConverter()).nullable()();
  TextColumn get digestionStatus => text()();
  TextColumn get digestionMode => text()();
  TextColumn get headline => text().nullable()();
  TextColumn get summary => text().nullable()();
  TextColumn get modalities => text().map(const StringListConverter())();
  TextColumn get brainDumpParentId =>
      text().nullable().references(Cards, #id, onDelete: KeyAction.setNull)();
  TextColumn get contextStamp => text().map(const JsonMapConverter())();

  /// Remaining derived fields (transcript, OCR, palette, table, links, mood, tags,
  /// entities, audio slice, user edits, digestion details) as one JSON object.
  TextColumn get derived => text().map(const JsonMapConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('RawInputRow')
class RawInputs extends Table {
  TextColumn get id => text()();
  TextColumn get cardId => text().references(Cards, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  IntColumn get ord => integer()();
  TextColumn get body => text().nullable()();
  TextColumn get mediaId => text().nullable().references(Media, #id)();
  TextColumn get mime => text().nullable()();
  RealColumn get durationSec => real().nullable()();
  TextColumn get sourceUrl => text().nullable()();
  TextColumn get fileName => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Original media bytes, stored unmodified (GR-04). `bytes` on web, `path` on mobile.
@DataClassName('MediaRow')
class Media extends Table {
  TextColumn get id => text()();
  TextColumn get mime => text()();
  TextColumn get sha256 => text().unique()();
  IntColumn get byteLength => integer()();
  BlobColumn get bytes => blob().nullable()();
  TextColumn get path => text().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  RealColumn get durationSec => real().nullable()();
  IntColumn get createdAt => integer().map(const UtcMicrosConverter())();

  /// Schema v3 (spec 03 task 3.1): the loudness envelope of an audio file, about 400 bytes
  /// (0 to 255, loudest = 255) drawn as the EVP waveform. It belongs to the recording, not
  /// to a card, so a Brain Dump master and its children share it. NULL until computed.
  BlobColumn get peaks => blob().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EmbeddingRow')
class Embeddings extends Table {
  TextColumn get cardId => text().references(Cards, #id, onDelete: KeyAction.cascade)();
  TextColumn get model => text()();
  IntColumn get dims => integer()();
  BlobColumn get vector => blob().map(const Float32BlobConverter())();

  @override
  Set<Column<Object>> get primaryKey => {cardId};
}

/// One row per unordered pair and type: `a_id < b_id` plus UNIQUE makes
/// self-links and duplicate edges impossible by construction (PBT P6).
@DataClassName('ThreadRow')
class Threads extends Table {
  TextColumn get id => text()();
  @ReferenceName('threadsAsA')
  TextColumn get aId => text().references(Cards, #id, onDelete: KeyAction.cascade)();
  @ReferenceName('threadsAsB')
  TextColumn get bId => text().references(Cards, #id, onDelete: KeyAction.cascade)();

  /// The card the thread was discovered from (the newer side of a contradiction).
  TextColumn get sourceCardId => text()();
  TextColumn get type => text()();
  TextColumn get explanation => text().withDefault(const Constant(''))();
  RealColumn get confidence => real()();
  IntColumn get createdAt => integer().map(const UtcMicrosConverter())();
  TextColumn get quotes => text().map(const JsonMapConverter()).nullable()();
  TextColumn get resolution => text().map(const JsonMapConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {aId, bId, type},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (a_id < b_id)',
    'CHECK (source_card_id IN (a_id, b_id))',
  ];
}

@DataClassName('ActionItemRow')
class ActionItems extends Table {
  TextColumn get id => text()();
  TextColumn get sourceCardId => text().references(Cards, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get contextSnippet => text().withDefault(const Constant(''))();
  IntColumn get dueDate => integer().map(const UtcMicrosConverter()).nullable()();
  TextColumn get dueGranularity => text().nullable()();
  TextColumn get status => text()();
  IntColumn get snoozedUntil => integer().map(const UtcMicrosConverter()).nullable()();
  IntColumn get completedAt => integer().map(const UtcMicrosConverter()).nullable()();
  BoolColumn get isGoal => boolean().withDefault(const Constant(false))();
  TextColumn get origin => text()();
  TextColumn get appliedCommandIds => text().map(const StringListConverter())();
  IntColumn get createdAt => integer().map(const UtcMicrosConverter())();
  IntColumn get updatedAt => integer().map(const UtcMicrosConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MicroStepRow')
class MicroSteps extends Table {
  TextColumn get id => text()();
  TextColumn get actionItemId => text().references(ActionItems, #id, onDelete: KeyAction.cascade)();
  IntColumn get ord => integer()();
  TextColumn get title => text()();
  IntColumn get minutes => integer().withDefault(const Constant(10))();
  IntColumn get slotStart => integer().map(const UtcMicrosConverter()).nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('DossierRow')
class Dossiers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get aliases => text().map(const StringListConverter())();

  /// `[{text, sourceCardId}]` as JSON.
  TextColumn get traits => text()();
  TextColumn get openActionItemIds => text().map(const StringListConverter())();
  IntColumn get lastUpdatedAt => integer().map(const UtcMicrosConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('DossierMentionRow')
class DossierMentions extends Table {
  TextColumn get dossierId => text().references(Dossiers, #id, onDelete: KeyAction.cascade)();
  TextColumn get cardId => text().references(Cards, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => {dossierId, cardId};
}

@DataClassName('NotificationRow')
class Notifications extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get title => text()();
  TextColumn get contextLine => text()();
  TextColumn get sourceCardId => text().references(Cards, #id, onDelete: KeyAction.cascade)();
  TextColumn get relatedCardIds => text().map(const StringListConverter()).nullable()();
  IntColumn get scheduledFor => integer().map(const UtcMicrosConverter())();
  BoolColumn get read => boolean().withDefault(const Constant(false))();
  TextColumn get dedupeKey => text().nullable().unique()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Small key/value store: audio and reduced-motion toggles, seed version, draft text.
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Schema v2 (spec 02 task 3.1): one digestion job per capture. Written in the same
/// transaction as the card, so a card is never saved without its job. The worker that
/// drains it lands in spec 02 task 6.
///
/// `(cardId, contentHash)` is the idempotency key sent with the digest request.
@DataClassName('OutboxJobRow')
@TableIndex(name: 'outbox_due', columns: {#state, #nextAt})
class OutboxJobs extends Table {
  TextColumn get id => text()();
  TextColumn get cardId => text().references(Cards, #id, onDelete: KeyAction.cascade)();
  TextColumn get contentHash => text()();

  /// The `DigestStep` names to run.
  TextColumn get steps => text().map(const StringListConverter())();
  IntColumn get attempt => integer().withDefault(const Constant(0))();
  IntColumn get nextAt => integer().map(const UtcMicrosConverter())();

  /// `queued | running | done | failed`.
  TextColumn get state => text().withDefault(const Constant('queued'))();
  TextColumn get remoteJobId => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcMicrosConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {cardId, contentHash},
  ];
}
