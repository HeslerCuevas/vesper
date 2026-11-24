import 'package:freezed_annotation/freezed_annotation.dart';

import 'utc_date_time_converter.dart';

part 'action_item.freezed.dart';
part 'action_item.g.dart';

enum ActionStatus { open, completed, dismissed, snoozed }

enum ActionOrigin { scribe, chronomancer, user }

enum DueGranularity { day, time }

/// A 10-minute starter action for a goal (REQ-ACT-03).
@freezed
abstract class MicroStep with _$MicroStep {
  const factory MicroStep({
    required String id,
    required String title,
    @Default(10) int estimatedMinutes,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? scheduledSlot,
    @Default(false) bool completed,
  }) = _MicroStep;

  factory MicroStep.fromJson(Map<String, dynamic> json) => _$MicroStepFromJson(json);
}

/// A unified calendar / to-do / reminder entry (SRS §6.1). Changed only by the reducer.
@freezed
abstract class ActionItem with _$ActionItem {
  const factory ActionItem({
    required String id,
    required String sourceCardId,
    required String title,
    @Default('') String contextSnippet,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
    DueGranularity? dueGranularity,
    @Default(ActionStatus.open) ActionStatus status,
    @UtcDateTimeConverter() DateTime? snoozedUntil,
    @UtcDateTimeConverter() DateTime? completedAt,
    @Default(false) bool isGoal,
    @Default(<MicroStep>[]) List<MicroStep> microSteps,
    required ActionOrigin origin,
    @Default(<String>[]) List<String> appliedCommandIds,
    @UtcDateTimeConverter() required DateTime createdAt,
    @UtcDateTimeConverter() required DateTime updatedAt,
  }) = _ActionItem;

  factory ActionItem.fromJson(Map<String, dynamic> json) => _$ActionItemFromJson(json);
}
