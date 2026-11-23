// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'action_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MicroStep _$MicroStepFromJson(Map<String, dynamic> json) => _MicroStep(
  id: json['id'] as String,
  title: json['title'] as String,
  estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 10,
  scheduledSlot: _$JsonConverterFromJson<String, DateTime>(
    json['scheduledSlot'],
    const UtcDateTimeConverter().fromJson,
  ),
  completed: json['completed'] as bool? ?? false,
);

Map<String, dynamic> _$MicroStepToJson(_MicroStep instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'estimatedMinutes': instance.estimatedMinutes,
  'scheduledSlot': _$JsonConverterToJson<String, DateTime>(
    instance.scheduledSlot,
    const UtcDateTimeConverter().toJson,
  ),
  'completed': instance.completed,
};

Value? _$JsonConverterFromJson<Json, Value>(Object? json, Value? Function(Json json) fromJson) =>
    json == null ? null : fromJson(json as Json);

Json? _$JsonConverterToJson<Json, Value>(Value? value, Json? Function(Value value) toJson) =>
    value == null ? null : toJson(value);

_ActionItem _$ActionItemFromJson(Map<String, dynamic> json) => _ActionItem(
  id: json['id'] as String,
  sourceCardId: json['sourceCardId'] as String,
  title: json['title'] as String,
  contextSnippet: json['contextSnippet'] as String? ?? '',
  dueDate: _$JsonConverterFromJson<String, DateTime>(
    json['dueDate'],
    const UtcDateTimeConverter().fromJson,
  ),
  dueGranularity: $enumDecodeNullable(_$DueGranularityEnumMap, json['dueGranularity']),
  status: $enumDecodeNullable(_$ActionStatusEnumMap, json['status']) ?? ActionStatus.open,
  snoozedUntil: _$JsonConverterFromJson<String, DateTime>(
    json['snoozedUntil'],
    const UtcDateTimeConverter().fromJson,
  ),
  completedAt: _$JsonConverterFromJson<String, DateTime>(
    json['completedAt'],
    const UtcDateTimeConverter().fromJson,
  ),
  isGoal: json['isGoal'] as bool? ?? false,
  microSteps:
      (json['microSteps'] as List<dynamic>?)
          ?.map((e) => MicroStep.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MicroStep>[],
  origin: $enumDecode(_$ActionOriginEnumMap, json['origin']),
  appliedCommandIds:
      (json['appliedCommandIds'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  createdAt: const UtcDateTimeConverter().fromJson(json['createdAt'] as String),
  updatedAt: const UtcDateTimeConverter().fromJson(json['updatedAt'] as String),
);

Map<String, dynamic> _$ActionItemToJson(_ActionItem instance) => <String, dynamic>{
  'id': instance.id,
  'sourceCardId': instance.sourceCardId,
  'title': instance.title,
  'contextSnippet': instance.contextSnippet,
  'dueDate': _$JsonConverterToJson<String, DateTime>(
    instance.dueDate,
    const UtcDateTimeConverter().toJson,
  ),
  'dueGranularity': ?_$DueGranularityEnumMap[instance.dueGranularity],
  'status': _$ActionStatusEnumMap[instance.status]!,
  'snoozedUntil': ?_$JsonConverterToJson<String, DateTime>(
    instance.snoozedUntil,
    const UtcDateTimeConverter().toJson,
  ),
  'completedAt': ?_$JsonConverterToJson<String, DateTime>(
    instance.completedAt,
    const UtcDateTimeConverter().toJson,
  ),
  'isGoal': instance.isGoal,
  'microSteps': instance.microSteps.map((e) => e.toJson()).toList(),
  'origin': _$ActionOriginEnumMap[instance.origin]!,
  'appliedCommandIds': instance.appliedCommandIds,
  'createdAt': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updatedAt': const UtcDateTimeConverter().toJson(instance.updatedAt),
};

const _$DueGranularityEnumMap = {DueGranularity.day: 'day', DueGranularity.time: 'time'};

const _$ActionStatusEnumMap = {
  ActionStatus.open: 'open',
  ActionStatus.completed: 'completed',
  ActionStatus.dismissed: 'dismissed',
  ActionStatus.snoozed: 'snoozed',
};

const _$ActionOriginEnumMap = {
  ActionOrigin.scribe: 'scribe',
  ActionOrigin.chronomancer: 'chronomancer',
  ActionOrigin.user: 'user',
};
