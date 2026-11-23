// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_card.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RawInput _$RawInputFromJson(Map<String, dynamic> json) => _RawInput(
  id: json['id'] as String,
  kind: $enumDecode(_$ModalityEnumMap, json['kind']),
  order: (json['order'] as num).toInt(),
  text: json['text'] as String?,
  mediaId: json['mediaId'] as String?,
  mime: json['mime'] as String?,
  durationSec: (json['durationSec'] as num?)?.toDouble(),
  sourceUrl: json['sourceUrl'] as String?,
  fileName: json['fileName'] as String?,
);

Map<String, dynamic> _$RawInputToJson(_RawInput instance) => <String, dynamic>{
  'id': instance.id,
  'kind': _$ModalityEnumMap[instance.kind]!,
  'order': instance.order,
  'text': ?instance.text,
  'mediaId': ?instance.mediaId,
  'mime': ?instance.mime,
  'durationSec': ?instance.durationSec,
  'sourceUrl': ?instance.sourceUrl,
  'fileName': ?instance.fileName,
};

const _$ModalityEnumMap = {
  Modality.text: 'text',
  Modality.audio: 'audio',
  Modality.image: 'image',
  Modality.url: 'url',
  Modality.file: 'file',
};

_Digestion _$DigestionFromJson(Map<String, dynamic> json) => _Digestion(
  status: $enumDecode(_$DigestionStatusEnumMap, json['status']),
  mode: $enumDecodeNullable(_$DigestionModeEnumMap, json['mode']) ?? DigestionMode.remote,
  failedSteps:
      (json['failedSteps'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$DigestStepEnumMap, e))
          .toList() ??
      const <DigestStep>[],
  updatedAt: _$JsonConverterFromJson<String, DateTime>(
    json['updatedAt'],
    const UtcDateTimeConverter().fromJson,
  ),
);

Map<String, dynamic> _$DigestionToJson(_Digestion instance) => <String, dynamic>{
  'status': _$DigestionStatusEnumMap[instance.status]!,
  'mode': _$DigestionModeEnumMap[instance.mode]!,
  'failedSteps': instance.failedSteps.map((e) => _$DigestStepEnumMap[e]!).toList(),
  'updatedAt': ?_$JsonConverterToJson<String, DateTime>(
    instance.updatedAt,
    const UtcDateTimeConverter().toJson,
  ),
};

const _$DigestionStatusEnumMap = {
  DigestionStatus.divining: 'divining',
  DigestionStatus.indexed: 'indexed',
  DigestionStatus.failed: 'failed',
};

const _$DigestionModeEnumMap = {DigestionMode.remote: 'remote', DigestionMode.local: 'local'};

const _$DigestStepEnumMap = {
  DigestStep.archivist: 'archivist',
  DigestStep.seer: 'seer',
  DigestStep.medium: 'medium',
  DigestStep.chronomancer: 'chronomancer',
  DigestStep.oracle: 'oracle',
  DigestStep.embed: 'embed',
  DigestStep.context: 'context',
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);

_LinkArchive _$LinkArchiveFromJson(Map<String, dynamic> json) => _LinkArchive(
  url: json['url'] as String,
  title: json['title'] as String?,
  faviconUrl: json['faviconUrl'] as String?,
  previewImageUrl: json['previewImageUrl'] as String?,
  snapshotText: json['snapshotText'] as String?,
  bullets:
      (json['bullets'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
);

Map<String, dynamic> _$LinkArchiveToJson(_LinkArchive instance) => <String, dynamic>{
  'url': instance.url,
  'title': ?instance.title,
  'faviconUrl': ?instance.faviconUrl,
  'previewImageUrl': ?instance.previewImageUrl,
  'snapshotText': ?instance.snapshotText,
  'bullets': instance.bullets,
};

_Embedding _$EmbeddingFromJson(Map<String, dynamic> json) => _Embedding(
  model: json['model'] as String,
  dims: (json['dims'] as num).toInt(),
  vector: (json['vector'] as List<dynamic>).map((e) => (e as num).toDouble()).toList(),
);

Map<String, dynamic> _$EmbeddingToJson(_Embedding instance) => <String, dynamic>{
  'model': instance.model,
  'dims': instance.dims,
  'vector': instance.vector,
};

_UserEdited _$UserEditedFromJson(Map<String, dynamic> json) =>
    _UserEdited(headline: json['headline'] as bool? ?? false, tags: json['tags'] as bool? ?? false);

Map<String, dynamic> _$UserEditedToJson(_UserEdited instance) => <String, dynamic>{
  'headline': instance.headline,
  'tags': instance.tags,
};

_MemoryCard _$MemoryCardFromJson(Map<String, dynamic> json) => _MemoryCard(
  id: json['id'] as String,
  createdAt: const UtcDateTimeConverter().fromJson(json['createdAt'] as String),
  lastInteractedAt: const UtcDateTimeConverter().fromJson(json['lastInteractedAt'] as String),
  isPinned: json['isPinned'] as bool? ?? false,
  rawInputs: (json['rawInputs'] as List<dynamic>)
      .map((e) => RawInput.fromJson(e as Map<String, dynamic>))
      .toList(),
  modalities: (json['modalities'] as List<dynamic>)
      .map((e) => $enumDecode(_$ModalityEnumMap, e))
      .toList(),
  digestion: Digestion.fromJson(json['digestion'] as Map<String, dynamic>),
  headline: json['headline'] as String?,
  summary: json['summary'] as String?,
  transcriptSegments: (json['transcriptSegments'] as List<dynamic>?)
      ?.map((e) => TranscriptSegment.fromJson(e as Map<String, dynamic>))
      .toList(),
  ocrText: json['ocrText'] as String?,
  visualDescription: json['visualDescription'] as String?,
  structuredTable: json['structuredTable'] == null
      ? null
      : StructuredTable.fromJson(json['structuredTable'] as Map<String, dynamic>),
  visualMetadata: json['visualMetadata'] == null
      ? null
      : VisualMetadata.fromJson(json['visualMetadata'] as Map<String, dynamic>),
  linkArchives: (json['linkArchives'] as List<dynamic>?)
      ?.map((e) => LinkArchive.fromJson(e as Map<String, dynamic>))
      .toList(),
  contextStamp: ContextStamp.fromJson(json['contextStamp'] as Map<String, dynamic>),
  moodProfile: json['moodProfile'] == null
      ? null
      : MoodProfile.fromJson(json['moodProfile'] as Map<String, dynamic>),
  topicTags:
      (json['topicTags'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
  entities:
      (json['entities'] as List<dynamic>?)
          ?.map((e) => Entity.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Entity>[],
  embedding: json['embedding'] == null
      ? null
      : Embedding.fromJson(json['embedding'] as Map<String, dynamic>),
  expiresAt: _$JsonConverterFromJson<String, DateTime>(
    json['expiresAt'],
    const UtcDateTimeConverter().fromJson,
  ),
  brainDumpParentId: json['brainDumpParentId'] as String?,
  audioSlice: json['audioSlice'] == null
      ? null
      : AudioSlice.fromJson(json['audioSlice'] as Map<String, dynamic>),
  userEdited: json['userEdited'] == null
      ? null
      : UserEdited.fromJson(json['userEdited'] as Map<String, dynamic>),
);

Map<String, dynamic> _$MemoryCardToJson(_MemoryCard instance) => <String, dynamic>{
  'id': instance.id,
  'createdAt': const UtcDateTimeConverter().toJson(instance.createdAt),
  'lastInteractedAt': const UtcDateTimeConverter().toJson(instance.lastInteractedAt),
  'isPinned': instance.isPinned,
  'rawInputs': instance.rawInputs.map((e) => e.toJson()).toList(),
  'modalities': instance.modalities.map((e) => _$ModalityEnumMap[e]!).toList(),
  'digestion': instance.digestion.toJson(),
  'headline': ?instance.headline,
  'summary': ?instance.summary,
  'transcriptSegments': ?instance.transcriptSegments?.map((e) => e.toJson()).toList(),
  'ocrText': ?instance.ocrText,
  'visualDescription': ?instance.visualDescription,
  'structuredTable': ?instance.structuredTable?.toJson(),
  'visualMetadata': ?instance.visualMetadata?.toJson(),
  'linkArchives': ?instance.linkArchives?.map((e) => e.toJson()).toList(),
  'contextStamp': instance.contextStamp.toJson(),
  'moodProfile': ?instance.moodProfile?.toJson(),
  'topicTags': instance.topicTags,
  'entities': instance.entities.map((e) => e.toJson()).toList(),
  'embedding': ?instance.embedding?.toJson(),
  'expiresAt': _$JsonConverterToJson<String, DateTime>(
    instance.expiresAt,
    const UtcDateTimeConverter().toJson,
  ),
  'brainDumpParentId': instance.brainDumpParentId,
  'audioSlice': ?instance.audioSlice?.toJson(),
  'userEdited': ?instance.userEdited?.toJson(),
};
