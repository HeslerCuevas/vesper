import 'package:freezed_annotation/freezed_annotation.dart';

import '../model/action_item.dart';
import '../model/memory_card.dart';
import '../model/memory_thread.dart';
import '../model/notification_event.dart';
import '../model/person_dossier.dart';
import '../model/utc_date_time_converter.dart';

part 'vault_snapshot.freezed.dart';
part 'vault_snapshot.g.dart';

@freezed
abstract class MediaEntry with _$MediaEntry {
  const factory MediaEntry({
    required String id,
    required String mime,

    /// Path relative to the snapshot file.
    required String path,
    String? sha256,
    int? width,
    int? height,
    double? durationSec,
  }) = _MediaEntry;

  factory MediaEntry.fromJson(Map<String, dynamic> json) => _$MediaEntryFromJson(json);
}

/// A whole vault in one document: the Guest Vault seed, exports and MCP input.
@freezed
abstract class VaultSnapshot with _$VaultSnapshot {
  const factory VaultSnapshot({
    @Default(VaultSnapshot.currentSchemaVersion) int schemaVersion,
    @UtcDateTimeConverter() required DateTime generatedAt,
    int? seedVersion,
    @Default(<MemoryCard>[]) List<MemoryCard> cards,
    @Default(<MemoryThread>[]) List<MemoryThread> threads,
    @Default(<ActionItem>[]) List<ActionItem> actionItems,
    @Default(<PersonDossier>[]) List<PersonDossier> dossiers,
    @Default(<NotificationEvent>[]) List<NotificationEvent> notifications,
    @Default(<MediaEntry>[]) List<MediaEntry> media,
  }) = _VaultSnapshot;

  static const int currentSchemaVersion = 1;

  factory VaultSnapshot.fromJson(Map<String, dynamic> json) => _$VaultSnapshotFromJson(json);
}
