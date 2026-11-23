// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'digest.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MediaKey _$MediaKeyFromJson(Map<String, dynamic> json) => _MediaKey(
  key: json['key'] as String,
  kind: $enumDecode(_$MediaKindEnumMap, json['kind']),
  mime: json['mime'] as String,
);

Map<String, dynamic> _$MediaKeyToJson(_MediaKey instance) => <String, dynamic>{
  'key': instance.key,
  'kind': _$MediaKindEnumMap[instance.kind]!,
  'mime': instance.mime,
};

const _$MediaKindEnumMap = {
  MediaKind.image: 'image',
  MediaKind.file: 'file',
  MediaKind.audio: 'audio',
};

_AudioRef _$AudioRefFromJson(Map<String, dynamic> json) => _AudioRef(
  key: json['key'] as String,
  durationSec: (json['durationSec'] as num).toDouble(),
  brainDump: json['brainDump'] as bool? ?? false,
);

Map<String, dynamic> _$AudioRefToJson(_AudioRef instance) => <String, dynamic>{
  'key': instance.key,
  'durationSec': instance.durationSec,
  'brainDump': instance.brainDump,
};

_DigestRequest _$DigestRequestFromJson(Map<String, dynamic> json) => _DigestRequest(
  cardId: json['cardId'] as String,
  contentHash: json['contentHash'] as String,
  capturedAt: const UtcDateTimeConverter().fromJson(json['capturedAt'] as String),
  timezone: json['timezone'] as String?,
  utcOffsetMinutes: (json['utcOffsetMinutes'] as num).toInt(),
  modalities: (json['modalities'] as List<dynamic>)
      .map((e) => $enumDecode(_$ModalityEnumMap, e))
      .toList(),
  text: json['text'] as String?,
  urls: (json['urls'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
  mediaKeys:
      (json['mediaKeys'] as List<dynamic>?)
          ?.map((e) => MediaKey.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MediaKey>[],
  audio: json['audio'] == null ? null : AudioRef.fromJson(json['audio'] as Map<String, dynamic>),
  neighbors:
      (json['neighbors'] as List<dynamic>?)
          ?.map((e) => NeighborSummary.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <NeighborSummary>[],
  steps: (json['steps'] as List<dynamic>).map((e) => $enumDecode(_$DigestStepEnumMap, e)).toList(),
);

Map<String, dynamic> _$DigestRequestToJson(_DigestRequest instance) => <String, dynamic>{
  'cardId': instance.cardId,
  'contentHash': instance.contentHash,
  'capturedAt': const UtcDateTimeConverter().toJson(instance.capturedAt),
  'timezone': ?instance.timezone,
  'utcOffsetMinutes': instance.utcOffsetMinutes,
  'modalities': instance.modalities.map((e) => _$ModalityEnumMap[e]!).toList(),
  'text': ?instance.text,
  'urls': instance.urls,
  'mediaKeys': instance.mediaKeys.map((e) => e.toJson()).toList(),
  'audio': ?instance.audio?.toJson(),
  'neighbors': instance.neighbors.map((e) => e.toJson()).toList(),
  'steps': instance.steps.map((e) => _$DigestStepEnumMap[e]!).toList(),
};

const _$ModalityEnumMap = {
  Modality.text: 'text',
  Modality.audio: 'audio',
  Modality.image: 'image',
  Modality.url: 'url',
  Modality.file: 'file',
};

const _$DigestStepEnumMap = {
  DigestStep.archivist: 'archivist',
  DigestStep.seer: 'seer',
  DigestStep.medium: 'medium',
  DigestStep.chronomancer: 'chronomancer',
  DigestStep.oracle: 'oracle',
  DigestStep.embed: 'embed',
  DigestStep.context: 'context',
};

_BrainDumpTopic _$BrainDumpTopicFromJson(Map<String, dynamic> json) => _BrainDumpTopic(
  title: json['title'] as String,
  boundarySec: (json['boundarySec'] as num).toDouble(),
);

Map<String, dynamic> _$BrainDumpTopicToJson(_BrainDumpTopic instance) => <String, dynamic>{
  'title': instance.title,
  'boundarySec': instance.boundarySec,
};

_BrainDumpTopics _$BrainDumpTopicsFromJson(Map<String, dynamic> json) => _BrainDumpTopics(
  topics: (json['topics'] as List<dynamic>)
      .map((e) => BrainDumpTopic.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$BrainDumpTopicsToJson(_BrainDumpTopics instance) => <String, dynamic>{
  'topics': instance.topics.map((e) => e.toJson()).toList(),
};

_ExtractedAction _$ExtractedActionFromJson(Map<String, dynamic> json) => _ExtractedAction(
  title: json['title'] as String,
  contextSnippet: json['contextSnippet'] as String? ?? '',
  dueDate: _$JsonConverterFromJson<String, DateTime>(
    json['dueDate'],
    const UtcDateTimeConverter().fromJson,
  ),
  dueGranularity: $enumDecodeNullable(_$DueGranularityEnumMap, json['dueGranularity']),
  isGoal: json['isGoal'] as bool?,
  microSteps: (json['microSteps'] as List<dynamic>?)?.map((e) => e as String).toList(),
);

Map<String, dynamic> _$ExtractedActionToJson(_ExtractedAction instance) => <String, dynamic>{
  'title': instance.title,
  'contextSnippet': instance.contextSnippet,
  'dueDate': _$JsonConverterToJson<String, DateTime>(
    instance.dueDate,
    const UtcDateTimeConverter().toJson,
  ),
  'dueGranularity': ?_$DueGranularityEnumMap[instance.dueGranularity],
  'isGoal': ?instance.isGoal,
  'microSteps': ?instance.microSteps,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

const _$DueGranularityEnumMap = {DueGranularity.day: 'day', DueGranularity.time: 'time'};

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);

_ExpiryProposal _$ExpiryProposalFromJson(Map<String, dynamic> json) => _ExpiryProposal(
  expiresAt: const UtcDateTimeConverter().fromJson(json['expiresAt'] as String),
  sourceSpan: json['sourceSpan'] as String,
);

Map<String, dynamic> _$ExpiryProposalToJson(_ExpiryProposal instance) => <String, dynamic>{
  'expiresAt': const UtcDateTimeConverter().toJson(instance.expiresAt),
  'sourceSpan': instance.sourceSpan,
};

_OracleContradiction _$OracleContradictionFromJson(Map<String, dynamic> json) =>
    _OracleContradiction(
      targetCardId: json['targetCardId'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      newSpan: json['newSpan'] as String,
      oldSpan: json['oldSpan'] as String,
      explanation: json['explanation'] as String? ?? '',
    );

Map<String, dynamic> _$OracleContradictionToJson(_OracleContradiction instance) =>
    <String, dynamic>{
      'targetCardId': instance.targetCardId,
      'confidence': instance.confidence,
      'newSpan': instance.newSpan,
      'oldSpan': instance.oldSpan,
      'explanation': instance.explanation,
    };

_OracleThread _$OracleThreadFromJson(Map<String, dynamic> json) => _OracleThread(
  targetCardId: json['targetCardId'] as String,
  explanation: json['explanation'] as String? ?? '',
);

Map<String, dynamic> _$OracleThreadToJson(_OracleThread instance) => <String, dynamic>{
  'targetCardId': instance.targetCardId,
  'explanation': instance.explanation,
};

_OracleTrait _$OracleTraitFromJson(Map<String, dynamic> json) =>
    _OracleTrait(personName: json['personName'] as String, text: json['text'] as String);

Map<String, dynamic> _$OracleTraitToJson(_OracleTrait instance) => <String, dynamic>{
  'personName': instance.personName,
  'text': instance.text,
};

_OracleResult _$OracleResultFromJson(Map<String, dynamic> json) => _OracleResult(
  contradictions:
      (json['contradictions'] as List<dynamic>?)
          ?.map((e) => OracleContradiction.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OracleContradiction>[],
  threads:
      (json['threads'] as List<dynamic>?)
          ?.map((e) => OracleThread.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OracleThread>[],
  dossierTraits:
      (json['dossierTraits'] as List<dynamic>?)
          ?.map((e) => OracleTrait.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OracleTrait>[],
);

Map<String, dynamic> _$OracleResultToJson(_OracleResult instance) => <String, dynamic>{
  'contradictions': instance.contradictions.map((e) => e.toJson()).toList(),
  'threads': instance.threads.map((e) => e.toJson()).toList(),
  'dossierTraits': instance.dossierTraits.map((e) => e.toJson()).toList(),
};

_DigestError _$DigestErrorFromJson(Map<String, dynamic> json) => _DigestError(
  code: $enumDecode(_$DigestErrorCodeEnumMap, json['code']),
  message: json['message'] as String,
);

Map<String, dynamic> _$DigestErrorToJson(_DigestError instance) => <String, dynamic>{
  'code': _$DigestErrorCodeEnumMap[instance.code]!,
  'message': instance.message,
};

const _$DigestErrorCodeEnumMap = {
  DigestErrorCode.invalidRequest: 'invalid_request',
  DigestErrorCode.quotaExhausted: 'quota_exhausted',
  DigestErrorCode.upstreamUnavailable: 'upstream_unavailable',
  DigestErrorCode.internal: 'internal',
};

_DigestResult _$DigestResultFromJson(Map<String, dynamic> json) => _DigestResult(
  jobId: json['jobId'] as String,
  cardId: json['cardId'] as String,
  status: $enumDecode(_$JobStatusEnumMap, json['status']),
  steps:
      (json['steps'] as Map<String, dynamic>?)?.map(
        (k, e) =>
            MapEntry($enumDecode(_$DigestStepEnumMap, k), $enumDecode(_$StepStatusEnumMap, e)),
      ) ??
      const <DigestStep, StepStatus>{},
  headline: json['headline'] as String?,
  summary: json['summary'] as String?,
  topicTags: (json['topicTags'] as List<dynamic>?)?.map((e) => e as String).toList(),
  entities: (json['entities'] as List<dynamic>?)
      ?.map((e) => Entity.fromJson(e as Map<String, dynamic>))
      .toList(),
  moodProfile: json['moodProfile'] == null
      ? null
      : MoodProfile.fromJson(json['moodProfile'] as Map<String, dynamic>),
  ocrText: json['ocrText'] as String?,
  visualDescription: json['visualDescription'] as String?,
  visualMetadata: json['visualMetadata'] == null
      ? null
      : VisualMetadata.fromJson(json['visualMetadata'] as Map<String, dynamic>),
  transcriptSegments: (json['transcriptSegments'] as List<dynamic>?)
      ?.map((e) => TranscriptSegment.fromJson(e as Map<String, dynamic>))
      .toList(),
  brainDump: json['brainDump'] == null
      ? null
      : BrainDumpTopics.fromJson(json['brainDump'] as Map<String, dynamic>),
  structuredTable: json['structuredTable'] == null
      ? null
      : StructuredTable.fromJson(json['structuredTable'] as Map<String, dynamic>),
  links: (json['links'] as List<dynamic>?)
      ?.map((e) => LinkArchive.fromJson(e as Map<String, dynamic>))
      .toList(),
  actionItems: (json['actionItems'] as List<dynamic>?)
      ?.map((e) => ExtractedAction.fromJson(e as Map<String, dynamic>))
      .toList(),
  expiry: json['expiry'] == null
      ? null
      : ExpiryProposal.fromJson(json['expiry'] as Map<String, dynamic>),
  oracle: json['oracle'] == null
      ? null
      : OracleResult.fromJson(json['oracle'] as Map<String, dynamic>),
  embedding: json['embedding'] == null
      ? null
      : Embedding.fromJson(json['embedding'] as Map<String, dynamic>),
  error: json['error'] == null ? null : DigestError.fromJson(json['error'] as Map<String, dynamic>),
);

Map<String, dynamic> _$DigestResultToJson(_DigestResult instance) => <String, dynamic>{
  'jobId': instance.jobId,
  'cardId': instance.cardId,
  'status': _$JobStatusEnumMap[instance.status]!,
  'steps': instance.steps.map((k, e) => MapEntry(_$DigestStepEnumMap[k]!, _$StepStatusEnumMap[e]!)),
  'headline': ?instance.headline,
  'summary': ?instance.summary,
  'topicTags': ?instance.topicTags,
  'entities': ?instance.entities?.map((e) => e.toJson()).toList(),
  'moodProfile': ?instance.moodProfile?.toJson(),
  'ocrText': ?instance.ocrText,
  'visualDescription': ?instance.visualDescription,
  'visualMetadata': ?instance.visualMetadata?.toJson(),
  'transcriptSegments': ?instance.transcriptSegments?.map((e) => e.toJson()).toList(),
  'brainDump': ?instance.brainDump?.toJson(),
  'structuredTable': ?instance.structuredTable?.toJson(),
  'links': ?instance.links?.map((e) => e.toJson()).toList(),
  'actionItems': ?instance.actionItems?.map((e) => e.toJson()).toList(),
  'expiry': ?instance.expiry?.toJson(),
  'oracle': ?instance.oracle?.toJson(),
  'embedding': ?instance.embedding?.toJson(),
  'error': ?instance.error?.toJson(),
};

const _$JobStatusEnumMap = {
  JobStatus.queued: 'queued',
  JobStatus.running: 'running',
  JobStatus.done: 'done',
  JobStatus.failed: 'failed',
};

const _$StepStatusEnumMap = {
  StepStatus.pending: 'pending',
  StepStatus.ok: 'ok',
  StepStatus.failed: 'failed',
  StepStatus.skipped: 'skipped',
};
