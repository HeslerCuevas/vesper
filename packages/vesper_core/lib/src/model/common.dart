import 'package:freezed_annotation/freezed_annotation.dart';

import 'utc_date_time_converter.dart';

part 'common.freezed.dart';
part 'common.g.dart';

/// Kind of raw input (contracts/common.schema.json#/definitions/modality).
enum Modality { text, audio, image, url, file }

/// Mood vocabulary used by the Archivist and Mood & Vibe search.
enum Vibe {
  inspired,
  stressed,
  excited,
  skeptical,
  funny,
  urgent,
  reflective,
  calm,
  curious,
  frustrated,
}

/// One Séance Crew step (plus the embed and context lookups).
enum DigestStep { archivist, seer, medium, chronomancer, oracle, embed, context }

@JsonEnum(fieldRename: FieldRename.snake)
enum WeatherCondition { clear, partlyCloudy, cloudy, fog, drizzle, rain, snow, thunderstorm }

enum DayOfWeek { mon, tue, wed, thu, fri, sat, sun }

enum EntityType { person, place, organization, book, tool, price, other }

@freezed
abstract class Entity with _$Entity {
  const factory Entity({required EntityType type, required String name, String? value}) = _Entity;

  factory Entity.fromJson(Map<String, dynamic> json) => _$EntityFromJson(json);
}

/// Where, what weather and when a capture happened (REQ-CAP-04). Never raw coordinates.
@freezed
abstract class ContextStamp with _$ContextStamp {
  const factory ContextStamp({
    String? locationName,
    WeatherCondition? weatherCondition,
    double? tempC,
    required DayOfWeek dayOfWeek,

    /// Local wall-clock time `HH:mm`, 24h.
    required String timeOfDay,
    required int utcOffsetMinutes,
    String? timezone,
  }) = _ContextStamp;

  factory ContextStamp.fromJson(Map<String, dynamic> json) => _$ContextStampFromJson(json);
}

@freezed
abstract class MoodProfile with _$MoodProfile {
  const factory MoodProfile({required Vibe primaryVibe, @Default(<Vibe>[]) List<Vibe> tags}) =
      _MoodProfile;

  factory MoodProfile.fromJson(Map<String, dynamic> json) => _$MoodProfileFromJson(json);
}

@freezed
abstract class VisualMetadata with _$VisualMetadata {
  const factory VisualMetadata({
    @Default(<String>[]) List<String> dominantColors,
    @Default(<String>[]) List<String> hexPalette,
    List<double>? paletteShares,
    @Default(<String>[]) List<String> layoutTags,
  }) = _VisualMetadata;

  factory VisualMetadata.fromJson(Map<String, dynamic> json) => _$VisualMetadataFromJson(json);
}

@freezed
abstract class TranscriptSegment with _$TranscriptSegment {
  const factory TranscriptSegment({
    required String text,
    required double startSec,
    required double endSec,
  }) = _TranscriptSegment;

  factory TranscriptSegment.fromJson(Map<String, dynamic> json) =>
      _$TranscriptSegmentFromJson(json);
}

/// Voice-to-Structured-Table output (REQ-CAP-06).
@freezed
abstract class StructuredTable with _$StructuredTable {
  const factory StructuredTable({required List<String> headers, required List<List<String>> rows}) =
      _StructuredTable;

  factory StructuredTable.fromJson(Map<String, dynamic> json) => _$StructuredTableFromJson(json);
}

/// A Brain Dump child's slice of the master recording (REQ-CAP-05).
@freezed
abstract class AudioSlice with _$AudioSlice {
  const factory AudioSlice({required double startSec, required double endSec}) = _AudioSlice;

  factory AudioSlice.fromJson(Map<String, dynamic> json) => _$AudioSliceFromJson(json);
}

/// What the client sends the Oracle about a nearby card.
@freezed
abstract class NeighborSummary with _$NeighborSummary {
  const factory NeighborSummary({
    required String id,
    required String headline,
    String? summary,
    @UtcDateTimeConverter() required DateTime createdAt,
    List<Entity>? entities,
  }) = _NeighborSummary;

  factory NeighborSummary.fromJson(Map<String, dynamic> json) => _$NeighborSummaryFromJson(json);
}
