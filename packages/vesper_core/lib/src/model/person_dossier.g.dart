// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'person_dossier.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DossierTrait _$DossierTraitFromJson(Map<String, dynamic> json) =>
    _DossierTrait(text: json['text'] as String, sourceCardId: json['sourceCardId'] as String);

Map<String, dynamic> _$DossierTraitToJson(_DossierTrait instance) => <String, dynamic>{
  'text': instance.text,
  'sourceCardId': instance.sourceCardId,
};

_PersonDossier _$PersonDossierFromJson(Map<String, dynamic> json) => _PersonDossier(
  id: json['id'] as String,
  name: json['name'] as String,
  aliases:
      (json['aliases'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
  aggregatedTraits:
      (json['aggregatedTraits'] as List<dynamic>?)
          ?.map((e) => DossierTrait.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <DossierTrait>[],
  mentionedInCardIds: (json['mentionedInCardIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  openActionItemIds:
      (json['openActionItemIds'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  lastUpdatedAt: const UtcDateTimeConverter().fromJson(json['lastUpdatedAt'] as String),
);

Map<String, dynamic> _$PersonDossierToJson(_PersonDossier instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'aliases': instance.aliases,
  'aggregatedTraits': instance.aggregatedTraits.map((e) => e.toJson()).toList(),
  'mentionedInCardIds': instance.mentionedInCardIds,
  'openActionItemIds': instance.openActionItemIds,
  'lastUpdatedAt': const UtcDateTimeConverter().toJson(instance.lastUpdatedAt),
};
