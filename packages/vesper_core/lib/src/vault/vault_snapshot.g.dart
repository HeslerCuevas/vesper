// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_snapshot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MediaEntry _$MediaEntryFromJson(Map<String, dynamic> json) => _MediaEntry(
  id: json['id'] as String,
  mime: json['mime'] as String,
  path: json['path'] as String,
  sha256: json['sha256'] as String?,
  width: (json['width'] as num?)?.toInt(),
  height: (json['height'] as num?)?.toInt(),
  durationSec: (json['durationSec'] as num?)?.toDouble(),
);

Map<String, dynamic> _$MediaEntryToJson(_MediaEntry instance) => <String, dynamic>{
  'id': instance.id,
  'mime': instance.mime,
  'path': instance.path,
  'sha256': ?instance.sha256,
  'width': ?instance.width,
  'height': ?instance.height,
  'durationSec': ?instance.durationSec,
};

_VaultSnapshot _$VaultSnapshotFromJson(Map<String, dynamic> json) => _VaultSnapshot(
  schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? VaultSnapshot.currentSchemaVersion,
  generatedAt: const UtcDateTimeConverter().fromJson(json['generatedAt'] as String),
  seedVersion: (json['seedVersion'] as num?)?.toInt(),
  cards:
      (json['cards'] as List<dynamic>?)
          ?.map((e) => MemoryCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MemoryCard>[],
  threads:
      (json['threads'] as List<dynamic>?)
          ?.map((e) => MemoryThread.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MemoryThread>[],
  actionItems:
      (json['actionItems'] as List<dynamic>?)
          ?.map((e) => ActionItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ActionItem>[],
  dossiers:
      (json['dossiers'] as List<dynamic>?)
          ?.map((e) => PersonDossier.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <PersonDossier>[],
  notifications:
      (json['notifications'] as List<dynamic>?)
          ?.map((e) => NotificationEvent.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <NotificationEvent>[],
  media:
      (json['media'] as List<dynamic>?)
          ?.map((e) => MediaEntry.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MediaEntry>[],
);

Map<String, dynamic> _$VaultSnapshotToJson(_VaultSnapshot instance) => <String, dynamic>{
  'schemaVersion': instance.schemaVersion,
  'generatedAt': const UtcDateTimeConverter().toJson(instance.generatedAt),
  'seedVersion': ?instance.seedVersion,
  'cards': instance.cards.map((e) => e.toJson()).toList(),
  'threads': instance.threads.map((e) => e.toJson()).toList(),
  'actionItems': instance.actionItems.map((e) => e.toJson()).toList(),
  'dossiers': instance.dossiers.map((e) => e.toJson()).toList(),
  'notifications': instance.notifications.map((e) => e.toJson()).toList(),
  'media': instance.media.map((e) => e.toJson()).toList(),
};
