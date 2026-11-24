import 'package:freezed_annotation/freezed_annotation.dart';

import 'common.dart';
import 'utc_date_time_converter.dart';

part 'memory_card.freezed.dart';
part 'memory_card.g.dart';

/// A preserved original payload (GR-04). Derived data never replaces it.
@freezed
abstract class RawInput with _$RawInput {
  const factory RawInput({
    required String id,
    required Modality kind,
    required int order,
    String? text,
    String? mediaId,
    String? mime,
    double? durationSec,
    String? sourceUrl,
    String? fileName,
  }) = _RawInput;

  factory RawInput.fromJson(Map<String, dynamic> json) => _$RawInputFromJson(json);
}

enum DigestionStatus { divining, indexed, failed }

enum DigestionMode { remote, local }

@freezed
abstract class Digestion with _$Digestion {
  const factory Digestion({
    required DigestionStatus status,
    @Default(DigestionMode.remote) DigestionMode mode,
    @Default(<DigestStep>[]) List<DigestStep> failedSteps,
    @UtcDateTimeConverter() DateTime? updatedAt,
  }) = _Digestion;

  factory Digestion.fromJson(Map<String, dynamic> json) => _$DigestionFromJson(json);
}

/// Archived link snapshot so the memory survives link rot (REQ-DIG-03).
@freezed
abstract class LinkArchive with _$LinkArchive {
  const factory LinkArchive({
    required String url,
    String? title,
    String? faviconUrl,
    String? previewImageUrl,
    String? snapshotText,
    @Default(<String>[]) List<String> bullets,
  }) = _LinkArchive;

  factory LinkArchive.fromJson(Map<String, dynamic> json) => _$LinkArchiveFromJson(json);
}

@freezed
abstract class Embedding with _$Embedding {
  const factory Embedding({
    required String model,
    required int dims,
    required List<double> vector,
  }) = _Embedding;

  factory Embedding.fromJson(Map<String, dynamic> json) => _$EmbeddingFromJson(json);
}

/// Fields the user overrode; re-digestion keeps them.
@freezed
abstract class UserEdited with _$UserEdited {
  const factory UserEdited({@Default(false) bool headline, @Default(false) bool tags}) =
      _UserEdited;

  factory UserEdited.fromJson(Map<String, dynamic> json) => _$UserEditedFromJson(json);
}

/// One memory, rendered as an archival Index Card (SRS §6.1).
@freezed
abstract class MemoryCard with _$MemoryCard {
  const factory MemoryCard({
    required String id,
    @UtcDateTimeConverter() required DateTime createdAt,
    @UtcDateTimeConverter() required DateTime lastInteractedAt,
    @Default(false) bool isPinned,
    required List<RawInput> rawInputs,
    required List<Modality> modalities,
    required Digestion digestion,
    String? headline,
    String? summary,
    List<TranscriptSegment>? transcriptSegments,
    String? ocrText,
    String? visualDescription,
    StructuredTable? structuredTable,
    VisualMetadata? visualMetadata,
    List<LinkArchive>? linkArchives,
    required ContextStamp contextStamp,
    MoodProfile? moodProfile,
    @Default(<String>[]) List<String> topicTags,
    @Default(<Entity>[]) List<Entity> entities,
    Embedding? embedding,

    /// Smart Expiry. `null` = permanent; such a card can never be deleted (GR-03).
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? expiresAt,
    @JsonKey(includeIfNull: true) String? brainDumpParentId,
    AudioSlice? audioSlice,
    UserEdited? userEdited,
  }) = _MemoryCard;

  factory MemoryCard.fromJson(Map<String, dynamic> json) => _$MemoryCardFromJson(json);
}
