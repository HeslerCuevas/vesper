// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'common.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Entity _$EntityFromJson(Map<String, dynamic> json) => _Entity(
  type: $enumDecode(_$EntityTypeEnumMap, json['type']),
  name: json['name'] as String,
  value: json['value'] as String?,
);

Map<String, dynamic> _$EntityToJson(_Entity instance) => <String, dynamic>{
  'type': _$EntityTypeEnumMap[instance.type]!,
  'name': instance.name,
  'value': ?instance.value,
};

const _$EntityTypeEnumMap = {
  EntityType.person: 'person',
  EntityType.place: 'place',
  EntityType.organization: 'organization',
  EntityType.book: 'book',
  EntityType.tool: 'tool',
  EntityType.price: 'price',
  EntityType.other: 'other',
};

_ContextStamp _$ContextStampFromJson(Map<String, dynamic> json) => _ContextStamp(
  locationName: json['locationName'] as String?,
  weatherCondition: $enumDecodeNullable(_$WeatherConditionEnumMap, json['weatherCondition']),
  tempC: (json['tempC'] as num?)?.toDouble(),
  dayOfWeek: $enumDecode(_$DayOfWeekEnumMap, json['dayOfWeek']),
  timeOfDay: json['timeOfDay'] as String,
  utcOffsetMinutes: (json['utcOffsetMinutes'] as num).toInt(),
  timezone: json['timezone'] as String?,
);

Map<String, dynamic> _$ContextStampToJson(_ContextStamp instance) => <String, dynamic>{
  'locationName': ?instance.locationName,
  'weatherCondition': ?_$WeatherConditionEnumMap[instance.weatherCondition],
  'tempC': ?instance.tempC,
  'dayOfWeek': _$DayOfWeekEnumMap[instance.dayOfWeek]!,
  'timeOfDay': instance.timeOfDay,
  'utcOffsetMinutes': instance.utcOffsetMinutes,
  'timezone': ?instance.timezone,
};

const _$WeatherConditionEnumMap = {
  WeatherCondition.clear: 'clear',
  WeatherCondition.partlyCloudy: 'partly_cloudy',
  WeatherCondition.cloudy: 'cloudy',
  WeatherCondition.fog: 'fog',
  WeatherCondition.drizzle: 'drizzle',
  WeatherCondition.rain: 'rain',
  WeatherCondition.snow: 'snow',
  WeatherCondition.thunderstorm: 'thunderstorm',
};

const _$DayOfWeekEnumMap = {
  DayOfWeek.mon: 'mon',
  DayOfWeek.tue: 'tue',
  DayOfWeek.wed: 'wed',
  DayOfWeek.thu: 'thu',
  DayOfWeek.fri: 'fri',
  DayOfWeek.sat: 'sat',
  DayOfWeek.sun: 'sun',
};

_MoodProfile _$MoodProfileFromJson(Map<String, dynamic> json) => _MoodProfile(
  primaryVibe: $enumDecode(_$VibeEnumMap, json['primaryVibe']),
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => $enumDecode(_$VibeEnumMap, e)).toList() ??
      const <Vibe>[],
);

Map<String, dynamic> _$MoodProfileToJson(_MoodProfile instance) => <String, dynamic>{
  'primaryVibe': _$VibeEnumMap[instance.primaryVibe]!,
  'tags': instance.tags.map((e) => _$VibeEnumMap[e]!).toList(),
};

const _$VibeEnumMap = {
  Vibe.inspired: 'inspired',
  Vibe.stressed: 'stressed',
  Vibe.excited: 'excited',
  Vibe.skeptical: 'skeptical',
  Vibe.funny: 'funny',
  Vibe.urgent: 'urgent',
  Vibe.reflective: 'reflective',
  Vibe.calm: 'calm',
  Vibe.curious: 'curious',
  Vibe.frustrated: 'frustrated',
};

_VisualMetadata _$VisualMetadataFromJson(Map<String, dynamic> json) => _VisualMetadata(
  dominantColors:
      (json['dominantColors'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  hexPalette:
      (json['hexPalette'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
  paletteShares: (json['paletteShares'] as List<dynamic>?)
      ?.map((e) => (e as num).toDouble())
      .toList(),
  layoutTags:
      (json['layoutTags'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
);

Map<String, dynamic> _$VisualMetadataToJson(_VisualMetadata instance) => <String, dynamic>{
  'dominantColors': instance.dominantColors,
  'hexPalette': instance.hexPalette,
  'paletteShares': ?instance.paletteShares,
  'layoutTags': instance.layoutTags,
};

_TranscriptSegment _$TranscriptSegmentFromJson(Map<String, dynamic> json) => _TranscriptSegment(
  text: json['text'] as String,
  startSec: (json['startSec'] as num).toDouble(),
  endSec: (json['endSec'] as num).toDouble(),
);

Map<String, dynamic> _$TranscriptSegmentToJson(_TranscriptSegment instance) => <String, dynamic>{
  'text': instance.text,
  'startSec': instance.startSec,
  'endSec': instance.endSec,
};

_StructuredTable _$StructuredTableFromJson(Map<String, dynamic> json) => _StructuredTable(
  headers: (json['headers'] as List<dynamic>).map((e) => e as String).toList(),
  rows: (json['rows'] as List<dynamic>)
      .map((e) => (e as List<dynamic>).map((e) => e as String).toList())
      .toList(),
);

Map<String, dynamic> _$StructuredTableToJson(_StructuredTable instance) => <String, dynamic>{
  'headers': instance.headers,
  'rows': instance.rows,
};

_AudioSlice _$AudioSliceFromJson(Map<String, dynamic> json) => _AudioSlice(
  startSec: (json['startSec'] as num).toDouble(),
  endSec: (json['endSec'] as num).toDouble(),
);

Map<String, dynamic> _$AudioSliceToJson(_AudioSlice instance) => <String, dynamic>{
  'startSec': instance.startSec,
  'endSec': instance.endSec,
};

_NeighborSummary _$NeighborSummaryFromJson(Map<String, dynamic> json) => _NeighborSummary(
  id: json['id'] as String,
  headline: json['headline'] as String,
  summary: json['summary'] as String?,
  createdAt: const UtcDateTimeConverter().fromJson(json['createdAt'] as String),
  entities: (json['entities'] as List<dynamic>?)
      ?.map((e) => Entity.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$NeighborSummaryToJson(_NeighborSummary instance) => <String, dynamic>{
  'id': instance.id,
  'headline': instance.headline,
  'summary': ?instance.summary,
  'createdAt': const UtcDateTimeConverter().toJson(instance.createdAt),
  'entities': ?instance.entities?.map((e) => e.toJson()).toList(),
};
