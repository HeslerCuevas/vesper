import 'package:freezed_annotation/freezed_annotation.dart';

import 'utc_date_time_converter.dart';

part 'notification_event.freezed.dart';
part 'notification_event.g.dart';

@JsonEnum(fieldRename: FieldRename.snake)
enum NotificationType { deadline, expiryWarning, serendipity, resurfaceDigest }

/// A memory-attached notification (REQ-ACT-04).
@freezed
abstract class NotificationEvent with _$NotificationEvent {
  const factory NotificationEvent({
    required String id,
    required NotificationType type,
    required String title,
    required String contextLine,
    required String sourceCardId,
    List<String>? relatedCardIds,
    @UtcDateTimeConverter() required DateTime scheduledFor,
    @Default(false) bool read,
    String? dedupeKey,
  }) = _NotificationEvent;

  factory NotificationEvent.fromJson(Map<String, dynamic> json) =>
      _$NotificationEventFromJson(json);
}
