import 'package:freezed_annotation/freezed_annotation.dart';

import 'action_item.dart';
import 'common.dart';
import 'memory_card.dart';
import 'utc_date_time_converter.dart';

part 'digest.freezed.dart';
part 'digest.g.dart';

enum MediaKind { image, file, audio }

@freezed
abstract class MediaKey with _$MediaKey {
  const factory MediaKey({required String key, required MediaKind kind, required String mime}) =
      _MediaKey;

  factory MediaKey.fromJson(Map<String, dynamic> json) => _$MediaKeyFromJson(json);
}

@freezed
abstract class AudioRef with _$AudioRef {
  const factory AudioRef({
    required String key,
    required double durationSec,
    @Default(false) bool brainDump,
  }) = _AudioRef;

  factory AudioRef.fromJson(Map<String, dynamic> json) => _$AudioRefFromJson(json);
}

/// `POST /v1/digest` body.
@freezed
abstract class DigestRequest with _$DigestRequest {
  const factory DigestRequest({
    required String cardId,
    required String contentHash,
    @UtcDateTimeConverter() required DateTime capturedAt,
    String? timezone,
    required int utcOffsetMinutes,
    required List<Modality> modalities,
    String? text,
    @Default(<String>[]) List<String> urls,
    @Default(<MediaKey>[]) List<MediaKey> mediaKeys,
    AudioRef? audio,
    @Default(<NeighborSummary>[]) List<NeighborSummary> neighbors,
    required List<DigestStep> steps,
  }) = _DigestRequest;

  factory DigestRequest.fromJson(Map<String, dynamic> json) => _$DigestRequestFromJson(json);
}

enum JobStatus { queued, running, done, failed }

enum StepStatus { pending, ok, failed, skipped }

@freezed
abstract class BrainDumpTopic with _$BrainDumpTopic {
  const factory BrainDumpTopic({required String title, required double boundarySec}) =
      _BrainDumpTopic;

  factory BrainDumpTopic.fromJson(Map<String, dynamic> json) => _$BrainDumpTopicFromJson(json);
}

@freezed
abstract class BrainDumpTopics with _$BrainDumpTopics {
  const factory BrainDumpTopics({required List<BrainDumpTopic> topics}) = _BrainDumpTopics;

  factory BrainDumpTopics.fromJson(Map<String, dynamic> json) => _$BrainDumpTopicsFromJson(json);
}

/// An action item as extracted by the Chronomancer, before it gets an id.
@freezed
abstract class ExtractedAction with _$ExtractedAction {
  const factory ExtractedAction({
    required String title,
    @Default('') String contextSnippet,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
    DueGranularity? dueGranularity,
    bool? isGoal,
    List<String>? microSteps,
  }) = _ExtractedAction;

  factory ExtractedAction.fromJson(Map<String, dynamic> json) => _$ExtractedActionFromJson(json);
}

@freezed
abstract class ExpiryProposal with _$ExpiryProposal {
  const factory ExpiryProposal({
    @UtcDateTimeConverter() required DateTime expiresAt,
    required String sourceSpan,
  }) = _ExpiryProposal;

  factory ExpiryProposal.fromJson(Map<String, dynamic> json) => _$ExpiryProposalFromJson(json);
}

@freezed
abstract class OracleContradiction with _$OracleContradiction {
  const factory OracleContradiction({
    required String targetCardId,
    required double confidence,
    required String newSpan,
    required String oldSpan,
    @Default('') String explanation,
  }) = _OracleContradiction;

  factory OracleContradiction.fromJson(Map<String, dynamic> json) =>
      _$OracleContradictionFromJson(json);
}

@freezed
abstract class OracleThread with _$OracleThread {
  const factory OracleThread({required String targetCardId, @Default('') String explanation}) =
      _OracleThread;

  factory OracleThread.fromJson(Map<String, dynamic> json) => _$OracleThreadFromJson(json);
}

@freezed
abstract class OracleTrait with _$OracleTrait {
  const factory OracleTrait({required String personName, required String text}) = _OracleTrait;

  factory OracleTrait.fromJson(Map<String, dynamic> json) => _$OracleTraitFromJson(json);
}

@freezed
abstract class OracleResult with _$OracleResult {
  const factory OracleResult({
    @Default(<OracleContradiction>[]) List<OracleContradiction> contradictions,
    @Default(<OracleThread>[]) List<OracleThread> threads,
    @Default(<OracleTrait>[]) List<OracleTrait> dossierTraits,
  }) = _OracleResult;

  factory OracleResult.fromJson(Map<String, dynamic> json) => _$OracleResultFromJson(json);
}

@JsonEnum(fieldRename: FieldRename.snake)
enum DigestErrorCode { invalidRequest, quotaExhausted, upstreamUnavailable, internal }

@freezed
abstract class DigestError with _$DigestError {
  const factory DigestError({required DigestErrorCode code, required String message}) =
      _DigestError;

  factory DigestError.fromJson(Map<String, dynamic> json) => _$DigestErrorFromJson(json);
}

/// `GET /v1/digest/{jobId}` response. Each step reports its own status (REQ-DIG-05).
@freezed
abstract class DigestResult with _$DigestResult {
  const factory DigestResult({
    required String jobId,
    required String cardId,
    required JobStatus status,
    @Default(<DigestStep, StepStatus>{}) Map<DigestStep, StepStatus> steps,
    String? headline,
    String? summary,
    List<String>? topicTags,
    List<Entity>? entities,
    MoodProfile? moodProfile,
    String? ocrText,
    String? visualDescription,
    VisualMetadata? visualMetadata,
    List<TranscriptSegment>? transcriptSegments,
    BrainDumpTopics? brainDump,
    StructuredTable? structuredTable,
    List<LinkArchive>? links,
    List<ExtractedAction>? actionItems,
    ExpiryProposal? expiry,
    OracleResult? oracle,
    Embedding? embedding,
    DigestError? error,
  }) = _DigestResult;

  factory DigestResult.fromJson(Map<String, dynamic> json) => _$DigestResultFromJson(json);
}
