import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';

/// Reads and writes the `notifications` table (spec 05, task 4).
///
/// A scheduled alert is keyed by `dedupeKey` (`deadline:<itemId>:24h`), so [reconcile] can
/// run as often as it likes: the same plan stores the same rows. An alert counts as sent once
/// its `scheduledFor` has passed; the bell lists only those.
class NotificationRepository {
  NotificationRepository(this._db);

  final VesperDatabase _db;

  /// Every stored alert, newest first, re-emitted on change. Alerts yet to come are included:
  /// the callers filter by the clock.
  Stream<List<NotificationEvent>> watchAll() =>
      (_db.select(_db.notifications)
            ..orderBy([(n) => OrderingTerm.desc(n.scheduledFor), (n) => OrderingTerm.desc(n.id)]))
          .watch()
          .map((rows) => [for (final r in rows) fromRow(r)]);

  Future<List<NotificationEvent>> all() async => [
    for (final r in await (_db.select(
      _db.notifications,
    )..orderBy([(n) => OrderingTerm.desc(n.scheduledFor)])).get())
      fromRow(r),
  ];

  /// Makes the stored scheduler alerts match [planned] at [now], in one transaction:
  ///
  /// - a planned alert not stored yet is added, unread;
  /// - one stored with another time is moved there and made unread again (the due date moved);
  /// - one stored with other words has them refreshed, and keeps its read flag;
  /// - a stored alert no longer planned is removed when it has not been sent yet, and kept as
  ///   history when it has.
  ///
  /// Other kinds (the Memory Echo digest, the demo alerts) are never touched. Returns whether
  /// anything changed.
  Future<bool> reconcile(
    List<PlannedNotification> planned, {
    required DateTime now,
    String Function()? newId,
  }) => _db.transaction(() async {
    final makeId = newId ?? Ulid.next;
    final rows = await _db.select(_db.notifications).get();
    final stored = {
      for (final r in rows)
        if (r.dedupeKey != null && NotificationPlanner.isPlannedKey(r.dedupeKey!)) r.dedupeKey!: r,
    };
    var changed = false;
    final keep = <String>{};
    for (final p in planned) {
      keep.add(p.dedupeKey);
      final row = stored[p.dedupeKey];
      if (row == null) {
        await _db
            .into(_db.notifications)
            .insert(
              NotificationsCompanion.insert(
                id: makeId(),
                type: _typeName(p.type),
                title: p.title,
                contextLine: p.contextLine,
                sourceCardId: p.sourceCardId,
                scheduledFor: p.scheduledFor,
                dedupeKey: Value(p.dedupeKey),
              ),
            );
        changed = true;
      } else if (row.scheduledFor != p.scheduledFor) {
        await (_db.update(_db.notifications)..where((n) => n.id.equals(row.id))).write(
          NotificationsCompanion(
            title: Value(p.title),
            contextLine: Value(p.contextLine),
            sourceCardId: Value(p.sourceCardId),
            scheduledFor: Value(p.scheduledFor),
            read: const Value(false),
          ),
        );
        changed = true;
      } else if (row.title != p.title ||
          row.contextLine != p.contextLine ||
          row.sourceCardId != p.sourceCardId) {
        await (_db.update(_db.notifications)..where((n) => n.id.equals(row.id))).write(
          NotificationsCompanion(
            title: Value(p.title),
            contextLine: Value(p.contextLine),
            sourceCardId: Value(p.sourceCardId),
          ),
        );
        changed = true;
      }
    }
    for (final MapEntry(:key, :value) in stored.entries) {
      if (keep.contains(key) || !value.scheduledFor.isAfter(now)) continue;
      await (_db.delete(_db.notifications)..where((n) => n.id.equals(value.id))).go();
      changed = true;
    }
    return changed;
  });

  /// Stores one alert that goes out at [at], with [dedupeKey]. A second call with the same
  /// key stores nothing and returns null (so an ordinary Memory Echo runs once a day).
  Future<NotificationEvent?> insert({
    required String dedupeKey,
    required NotificationType type,
    required String title,
    required String contextLine,
    required String sourceCardId,
    required DateTime at,
    List<String>? relatedCardIds,
    String? id,
  }) => _db.transaction(() async {
    final dup = await (_db.select(
      _db.notifications,
    )..where((n) => n.dedupeKey.equals(dedupeKey))).getSingleOrNull();
    if (dup != null) return null;
    final eventId = id ?? Ulid.next(at: at);
    await _db
        .into(_db.notifications)
        .insert(
          NotificationsCompanion.insert(
            id: eventId,
            type: _typeName(type),
            title: title,
            contextLine: contextLine,
            sourceCardId: sourceCardId,
            relatedCardIds: Value(relatedCardIds),
            scheduledFor: at.toUtc(),
            dedupeKey: Value(dedupeKey),
          ),
        );
    return fromRow(
      await (_db.select(_db.notifications)..where((n) => n.id.equals(eventId))).getSingle(),
    );
  });

  Future<void> markRead(String id, {bool read = true}) => (_db.update(
    _db.notifications,
  )..where((n) => n.id.equals(id))).write(NotificationsCompanion(read: Value(read)));

  /// Marks every alert sent by [now] as read.
  Future<void> markAllRead(DateTime now) =>
      (_db.update(
            _db.notifications,
          )..where((n) => n.scheduledFor.isSmallerOrEqualValue(now.toUtc().microsecondsSinceEpoch)))
          .write(const NotificationsCompanion(read: Value(true)));

  static String _typeName(NotificationType type) => switch (type) {
    NotificationType.deadline => 'deadline',
    NotificationType.expiryWarning => 'expiry_warning',
    NotificationType.serendipity => 'serendipity',
    NotificationType.resurfaceDigest => 'resurface_digest',
  };

  static NotificationType _typeOf(String name) => switch (name) {
    'expiry_warning' => NotificationType.expiryWarning,
    'serendipity' => NotificationType.serendipity,
    'resurface_digest' => NotificationType.resurfaceDigest,
    _ => NotificationType.deadline,
  };

  static NotificationEvent fromRow(NotificationRow row) => NotificationEvent(
    id: row.id,
    type: _typeOf(row.type),
    title: row.title,
    contextLine: row.contextLine,
    sourceCardId: row.sourceCardId,
    relatedCardIds: row.relatedCardIds,
    scheduledFor: row.scheduledFor,
    read: row.read,
    dedupeKey: row.dedupeKey,
  );
}
