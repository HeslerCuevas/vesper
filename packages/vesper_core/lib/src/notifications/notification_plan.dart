import 'package:meta/meta.dart';

import '../model/action_item.dart';
import '../model/common.dart';
import '../model/memory_card.dart';
import '../model/notification_event.dart';
import '../tasks/task_reducer.dart';

/// How long before a due date or an expiry an alert goes out (spec 05, Requirement 6.3).
enum AlertOffset {
  /// 24 hours before a due date.
  dayBefore('24h', Duration(hours: 24)),

  /// One hour before a due date or an expiry.
  hourBefore('1h', Duration(hours: 1)),

  /// Ten minutes before an expiry.
  tenMinutesBefore('10m', Duration(minutes: 10));

  const AlertOffset(this.tag, this.before);

  /// The part of the dedupe key that names the offset.
  final String tag;
  final Duration before;
}

/// One alert the scheduler wants to exist: everything the `notifications` table stores, bar
/// the id and the read flag.
@immutable
final class PlannedNotification {
  const PlannedNotification({
    required this.dedupeKey,
    required this.type,
    required this.title,
    required this.contextLine,
    required this.sourceCardId,
    required this.scheduledFor,
  });

  /// `(sourceId, kind, offset)`: `deadline:<itemId>:24h`, `expiry_warning:<cardId>:10m`.
  /// Planning the same thing twice gives the same key, so storing it twice is idempotent.
  final String dedupeKey;
  final NotificationType type;
  final String title;
  final String contextLine;
  final String sourceCardId;

  /// When it goes out (UTC).
  final DateTime scheduledFor;

  @override
  bool operator ==(Object other) =>
      other is PlannedNotification &&
      other.dedupeKey == dedupeKey &&
      other.type == type &&
      other.title == title &&
      other.contextLine == contextLine &&
      other.sourceCardId == sourceCardId &&
      other.scheduledFor == scheduledFor;

  @override
  int get hashCode => Object.hash(dedupeKey, type, title, contextLine, sourceCardId, scheduledFor);

  @override
  String toString() => 'PlannedNotification($dedupeKey at $scheduledFor: $contextLine)';
}

/// The words of a memory-attached alert (spec 05, Requirement 6.2). A notification is useful
/// on its own: the title, then one sentence that says what is due and where it came from.
abstract final class NotificationText {
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// What kind of capture [card] is, in a person's words: "voice note", "screenshot", "link",
  /// "file" or "note". A voice recording wins over an image, an image over a link.
  static String formatOf(MemoryCard card) {
    final kinds = card.modalities.toSet();
    if (kinds.contains(Modality.audio)) return 'voice note';
    if (kinds.contains(Modality.image)) return 'screenshot';
    if (kinds.contains(Modality.url)) return 'link';
    if (kinds.contains(Modality.file)) return 'file';
    return 'note';
  }

  /// `Nov 18`: the local date of [instant], without a year.
  static String monthDay(DateTime instant) {
    final local = instant.toLocal();
    return '${_months[local.month - 1]} ${local.day}';
  }

  static String _clock(DateTime local) {
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour12:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  /// `Due tomorrow`, `Due today`, `Due Friday at 6:00 PM`, `Due in 1 hour`, as read at
  /// [firesAt]. A date with no time of day reads `Due today` even an hour before.
  static String dueWhen(DateTime due, DueGranularity? granularity, {required DateTime firesAt}) {
    final dueLocal = due.toLocal();
    final timed = granularity == DueGranularity.time;
    final left = due.difference(firesAt);
    if (timed && left > Duration.zero && left <= const Duration(minutes: 90)) {
      return left.inMinutes >= 45 ? 'Due in 1 hour' : 'Due in ${_minutes(left)}';
    }
    // Whole calendar days between the two local dates, safe across a clock change.
    final span = _daysBetween(firesAt.toLocal(), dueLocal);
    final at = timed ? ' at ${_clock(dueLocal)}' : '';
    if (span < 0) return 'Overdue';
    if (span == 0) return 'Due today$at';
    if (span == 1) return 'Due tomorrow$at';
    if (span < 7) return 'Due ${_weekdays[dueLocal.weekday - 1]}$at';
    return 'Due ${monthDay(due)}$at';
  }

  /// `Expires in 1 hour` or `Expires in 10 minutes`.
  static String expiresWhen(Duration before) => before >= const Duration(minutes: 55)
      ? 'Expires in 1 hour'
      : 'Expires in ${_minutes(before)}';

  static String _minutes(Duration d) {
    final m = d.inMinutes < 1 ? 1 : d.inMinutes;
    return '$m ${m == 1 ? 'minute' : 'minutes'}';
  }

  static int _daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  /// The one sentence under the title: `Due tomorrow, from your screenshot on Nov 18`. The
  /// design system keeps metadata in plain prose, so the two parts join with a comma.
  static String contextLine(String when, MemoryCard? card) {
    if (card == null) return when;
    return '$when, from your ${formatOf(card)} on ${monthDay(card.createdAt)}';
  }
}

/// What alerts should exist for the items and memories as they are (spec 05, Requirement 6.3
/// and design, Notifications).
///
/// - `deadline`: 24 hours and 1 hour before each open or snoozed item's due date.
/// - `expiry_warning`: 1 hour and 10 minutes before each memory's expiry.
///
/// The plan is a pure function of its inputs, so planning again after a resume, a date change
/// or a time-zone change gives the same keys and instants (UTC), with only the words
/// refreshed.
abstract final class NotificationPlanner {
  /// An alert whose moment passed longer ago than this, while the thing it warns about is
  /// still ahead, is not made: it would only be noise. A shorter lapse (the app was closed
  /// overnight) still goes out, late, when the app opens.
  static const Duration catchUp = Duration(hours: 6);

  static const List<AlertOffset> deadlineOffsets = [AlertOffset.dayBefore, AlertOffset.hourBefore];
  static const List<AlertOffset> expiryOffsets = [
    AlertOffset.hourBefore,
    AlertOffset.tenMinutesBefore,
  ];

  static String deadlineKey(String itemId, AlertOffset offset) => 'deadline:$itemId:${offset.tag}';

  static String expiryKey(String cardId, AlertOffset offset) =>
      'expiry_warning:$cardId:${offset.tag}';

  /// Whether [key] belongs to the scheduler (a deadline or an expiry warning). Other kinds,
  /// such as the Memory Echo digest and the demo alerts, are left alone by a recompute.
  static bool isPlannedKey(String key) =>
      key.startsWith('deadline:') || key.startsWith('expiry_warning:');

  /// Every alert to keep at [now] for [items] and [cards]. A thing already past (a due date
  /// or an expiry before [now]) plans nothing.
  static List<PlannedNotification> plan({
    required Iterable<ActionItem> items,
    required Iterable<MemoryCard> cards,
    required DateTime now,
  }) {
    final byId = {for (final c in cards) c.id: c};
    final planned = <PlannedNotification>[];

    bool worthMaking(DateTime at) => at.isAfter(now.subtract(catchUp));

    for (final item in items) {
      final due = item.dueDate;
      if (!item.isPending || due == null || !due.isAfter(now)) continue;
      final card = byId[item.sourceCardId];
      if (card == null) continue;
      for (final offset in deadlineOffsets) {
        final at = due.subtract(offset.before).toUtc();
        if (!worthMaking(at)) continue;
        planned.add(
          PlannedNotification(
            dedupeKey: deadlineKey(item.id, offset),
            type: NotificationType.deadline,
            title: item.title,
            contextLine: NotificationText.contextLine(
              NotificationText.dueWhen(due, item.dueGranularity, firesAt: at),
              card,
            ),
            sourceCardId: card.id,
            scheduledFor: at,
          ),
        );
      }
    }

    for (final card in cards) {
      final expiry = card.expiresAt;
      if (expiry == null || !expiry.isAfter(now)) continue;
      for (final offset in expiryOffsets) {
        final at = expiry.subtract(offset.before).toUtc();
        if (!worthMaking(at)) continue;
        planned.add(
          PlannedNotification(
            dedupeKey: expiryKey(card.id, offset),
            type: NotificationType.expiryWarning,
            title: (card.headline ?? '').trim().isEmpty ? 'A memory' : card.headline!.trim(),
            contextLine: NotificationText.contextLine(
              NotificationText.expiresWhen(offset.before),
              card,
            ),
            sourceCardId: card.id,
            scheduledFor: at,
          ),
        );
      }
    }
    planned.sort((a, b) {
      final c = a.scheduledFor.compareTo(b.scheduledFor);
      return c != 0 ? c : a.dedupeKey.compareTo(b.dedupeKey);
    });
    return planned;
  }
}
