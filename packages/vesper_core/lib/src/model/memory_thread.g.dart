// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_thread.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ThreadQuotes _$ThreadQuotesFromJson(Map<String, dynamic> json) => _ThreadQuotes(
  sourceSpan: json['sourceSpan'] as String,
  targetSpan: json['targetSpan'] as String,
);

Map<String, dynamic> _$ThreadQuotesToJson(_ThreadQuotes instance) => <String, dynamic>{
  'sourceSpan': instance.sourceSpan,
  'targetSpan': instance.targetSpan,
};

_ThreadResolution _$ThreadResolutionFromJson(Map<String, dynamic> json) => _ThreadResolution(
  state: $enumDecode(_$ResolutionStateEnumMap, json['state']),
  note: json['note'] as String?,
  at: const UtcDateTimeConverter().fromJson(json['at'] as String),
);

Map<String, dynamic> _$ThreadResolutionToJson(_ThreadResolution instance) => <String, dynamic>{
  'state': _$ResolutionStateEnumMap[instance.state]!,
  'note': ?instance.note,
  'at': const UtcDateTimeConverter().toJson(instance.at),
};

const _$ResolutionStateEnumMap = {
  ResolutionState.dismissed: 'dismissed',
  ResolutionState.resolved: 'resolved',
};

_MemoryThread _$MemoryThreadFromJson(Map<String, dynamic> json) => _MemoryThread(
  id: json['id'] as String,
  sourceCardId: json['sourceCardId'] as String,
  targetCardId: json['targetCardId'] as String,
  relationshipType: $enumDecode(_$RelationshipTypeEnumMap, json['relationshipType']),
  explanation: json['explanation'] as String? ?? '',
  confidenceScore: (json['confidenceScore'] as num).toDouble(),
  createdAt: const UtcDateTimeConverter().fromJson(json['createdAt'] as String),
  quotes: json['quotes'] == null
      ? null
      : ThreadQuotes.fromJson(json['quotes'] as Map<String, dynamic>),
  resolution: json['resolution'] == null
      ? null
      : ThreadResolution.fromJson(json['resolution'] as Map<String, dynamic>),
);

Map<String, dynamic> _$MemoryThreadToJson(_MemoryThread instance) => <String, dynamic>{
  'id': instance.id,
  'sourceCardId': instance.sourceCardId,
  'targetCardId': instance.targetCardId,
  'relationshipType': _$RelationshipTypeEnumMap[instance.relationshipType]!,
  'explanation': instance.explanation,
  'confidenceScore': instance.confidenceScore,
  'createdAt': const UtcDateTimeConverter().toJson(instance.createdAt),
  'quotes': ?instance.quotes?.toJson(),
  'resolution': ?instance.resolution?.toJson(),
};

const _$RelationshipTypeEnumMap = {
  RelationshipType.semanticLink: 'semantic_link',
  RelationshipType.contradiction: 'contradiction',
  RelationshipType.serendipity: 'serendipity',
};
