import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';

/// Converts between `MemoryCard` (the contract model) and its rows.
///
/// Queried fields are columns; every other field round-trips through the JSON
/// `derived` column using the model's own serializer, so the stored shape is
/// always the contract shape.
abstract final class CardMapper {
  /// Keys stored as dedicated columns or tables, never in `derived`.
  static const _columnKeys = {
    'id',
    'createdAt',
    'lastInteractedAt',
    'isPinned',
    'expiresAt',
    'headline',
    'summary',
    'modalities',
    'brainDumpParentId',
    'contextStamp',
    'rawInputs',
    'embedding',
  };

  static CardsCompanion toCompanion(MemoryCard card) {
    final json = card.toJson();
    return CardsCompanion.insert(
      id: card.id,
      createdAt: card.createdAt,
      lastInteractedAt: card.lastInteractedAt,
      isPinned: Value(card.isPinned),
      expiresAt: Value(card.expiresAt),
      digestionStatus: card.digestion.status.name,
      digestionMode: card.digestion.mode.name,
      headline: Value(card.headline),
      summary: Value(card.summary),
      modalities: [for (final m in card.modalities) m.name],
      brainDumpParentId: Value(card.brainDumpParentId),
      contextStamp: card.contextStamp.toJson(),
      derived: {
        for (final e in json.entries)
          if (!_columnKeys.contains(e.key)) e.key: e.value,
      },
    );
  }

  static List<RawInputsCompanion> rawInputCompanions(MemoryCard card) => [
    for (final r in card.rawInputs)
      RawInputsCompanion.insert(
        id: r.id,
        cardId: card.id,
        kind: r.kind.name,
        ord: r.order,
        body: Value(r.text),
        mediaId: Value(r.mediaId),
        mime: Value(r.mime),
        durationSec: Value(r.durationSec),
        sourceUrl: Value(r.sourceUrl),
        fileName: Value(r.fileName),
      ),
  ];

  static RawInput rawInputFromRow(RawInputRow row) => RawInput(
    id: row.id,
    kind: Modality.values.byName(row.kind),
    order: row.ord,
    text: row.body,
    mediaId: row.mediaId,
    mime: row.mime,
    durationSec: row.durationSec,
    sourceUrl: row.sourceUrl,
    fileName: row.fileName,
  );

  /// Rebuilds the card. The embedding is not attached (it lives in its own table
  /// and is loaded by the embedding index, spec 04).
  static MemoryCard fromRows(CardRow row, List<RawInputRow> raws) {
    final sorted = [...raws]..sort((a, b) => a.ord.compareTo(b.ord));
    return MemoryCard.fromJson({
      ...row.derived,
      'id': row.id,
      'createdAt': const UtcDateTimeConverter().toJson(row.createdAt),
      'lastInteractedAt': const UtcDateTimeConverter().toJson(row.lastInteractedAt),
      'isPinned': row.isPinned,
      'expiresAt': row.expiresAt == null
          ? null
          : const UtcDateTimeConverter().toJson(row.expiresAt!),
      'headline': ?row.headline,
      'summary': ?row.summary,
      'modalities': row.modalities,
      'brainDumpParentId': row.brainDumpParentId,
      'contextStamp': row.contextStamp,
      'rawInputs': [for (final r in sorted) rawInputFromRow(r).toJson()],
    });
  }

  /// The full-text document for `cards_fts` (spec 01 Requirement 3.2).
  static Map<String, String> ftsDocument(MemoryCard card) {
    String join(Iterable<String?> parts) =>
        parts.whereType<String>().where((s) => s.trim().isNotEmpty).join('\n');
    final stamp = card.contextStamp;
    return {
      'headline': card.headline ?? '',
      'body': join([
        ...card.rawInputs.map((r) => r.text),
        ...card.rawInputs.map((r) => r.sourceUrl),
        ...card.rawInputs.map((r) => r.fileName),
        card.summary,
        card.visualDescription,
        ...?card.visualMetadata?.dominantColors,
        ...?card.visualMetadata?.layoutTags,
        ...?card.structuredTable?.headers,
        ...?card.structuredTable?.rows.expand((r) => r),
      ]),
      'transcript': join(card.transcriptSegments?.map((s) => s.text) ?? const []),
      'ocr': card.ocrText ?? '',
      'snapshot': join([
        for (final l in card.linkArchives ?? const <LinkArchive>[]) ...[
          l.title,
          l.snapshotText,
          ...l.bullets,
        ],
      ]),
      'tags': card.topicTags.join(' '),
      'entities': join(card.entities.map((e) => e.name)),
      'stamp': join([
        stamp.locationName,
        stamp.weatherCondition?.name,
        stamp.dayOfWeek.name,
        stamp.timeOfDay,
      ]),
    };
  }
}
