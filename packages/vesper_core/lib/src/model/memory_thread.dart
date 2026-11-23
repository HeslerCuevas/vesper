import 'package:freezed_annotation/freezed_annotation.dart';

import 'utc_date_time_converter.dart';

part 'memory_thread.freezed.dart';
part 'memory_thread.g.dart';

@JsonEnum(fieldRename: FieldRename.snake)
enum RelationshipType { semanticLink, contradiction, serendipity }

enum ResolutionState { dismissed, resolved }

/// The conflicting spans of a contradiction, each a substring of its card's text.
@freezed
abstract class ThreadQuotes with _$ThreadQuotes {
  const factory ThreadQuotes({required String sourceSpan, required String targetSpan}) =
      _ThreadQuotes;

  factory ThreadQuotes.fromJson(Map<String, dynamic> json) => _$ThreadQuotesFromJson(json);
}

@freezed
abstract class ThreadResolution with _$ThreadResolution {
  const factory ThreadResolution({
    required ResolutionState state,
    String? note,
    @UtcDateTimeConverter() required DateTime at,
  }) = _ThreadResolution;

  factory ThreadResolution.fromJson(Map<String, dynamic> json) => _$ThreadResolutionFromJson(json);
}

/// A relationship edge between two cards (SRS §6.1).
@freezed
abstract class MemoryThread with _$MemoryThread {
  const factory MemoryThread({
    required String id,
    required String sourceCardId,
    required String targetCardId,
    required RelationshipType relationshipType,
    @Default('') String explanation,
    required double confidenceScore,
    @UtcDateTimeConverter() required DateTime createdAt,
    ThreadQuotes? quotes,
    ThreadResolution? resolution,
  }) = _MemoryThread;

  factory MemoryThread.fromJson(Map<String, dynamic> json) => _$MemoryThreadFromJson(json);
}
