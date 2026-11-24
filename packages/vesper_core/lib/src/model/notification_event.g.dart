// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NotificationEvent _$NotificationEventFromJson(Map<String, dynamic> json) => _NotificationEvent(
  id: json['id'] as String,
  type: $enumDecode(_$NotificationTypeEnumMap, json['type']),
  title: json['title'] as String,
  contextLine: json['contextLine'] as String,
  sourceCardId: json['sourceCardId'] as String,
  relatedCardIds: (json['relatedCardIds'] as List<dynamic>?)?.map((e) => e as String).toList(),
  scheduledFor: const UtcDateTimeConverter().fromJson(json['scheduledFor'] as String),
  read: json['read'] as bool? ?? false,
  dedupeKey: json['dedupeKey'] as String?,
);

Map<String, dynamic> _$NotificationEventToJson(_NotificationEvent instance) => <String, dynamic>{
  'id': instance.id,
  'type': _$NotificationTypeEnumMap[instance.type]!,
  'title': instance.title,
  'contextLine': instance.contextLine,
  'sourceCardId': instance.sourceCardId,
  'relatedCardIds': ?instance.relatedCardIds,
  'scheduledFor': const UtcDateTimeConverter().toJson(instance.scheduledFor),
  'read': instance.read,
  'dedupeKey': ?instance.dedupeKey,
};

const _$NotificationTypeEnumMap = {
  NotificationType.deadline: 'deadline',
  NotificationType.expiryWarning: 'expiry_warning',
  NotificationType.serendipity: 'serendipity',
  NotificationType.resurfaceDigest: 'resurface_digest',
};
