import '../model/action_item.dart';
import '../model/common.dart';
import '../model/memory_card.dart';
import 'vault_snapshot.dart';

/// Where a Guest Vault memory sits in the calendar, whatever day the vault is opened.
///
/// Moving the whole seed by one amount keeps "3 days ago" true, but a memory that must be "last
/// Tuesday" or "earlier this month" for a sample query to find it depends on the weekday and the
/// month of the day it is opened, so those memories are placed by the calendar (spec 04, task
/// 12.1).
sealed class SeedAnchor {
  const SeedAnchor();

  /// The instant, in UTC, this anchor means when "now" is [now] (a local wall-clock time).
  DateTime resolve(DateTime now);
}

/// A wall-clock time on the same clock as [like] (UTC, or the local zone), as a UTC instant.
DateTime _wall(DateTime like, int y, int m, int d, [int h = 0, int min = 0]) =>
    (like.isUtc ? DateTime.utc(y, m, d, h, min) : DateTime(y, m, d, h, min)).toUtc();

/// The most recent [weekday] before today (the same day a week ago when today is that weekday), at
/// [hour]:[minute] on the wall clock it is given. This is what "last Tuesday" means to the query
/// parser.
class LastWeekday extends SeedAnchor {
  const LastWeekday(this.weekday, {this.hour = 12, this.minute = 0});

  /// `DateTime.monday` to `DateTime.sunday`.
  final int weekday;
  final int hour;
  final int minute;

  @override
  DateTime resolve(DateTime now) {
    var back = (now.weekday - weekday) % 7;
    if (back == 0) back = 7;
    // Calendar arithmetic, not 24-hour steps: a day with a clock change still lands on the date.
    return _wall(now, now.year, now.month, now.day - back, hour, minute);
  }
}

/// A moment earlier this month: [fraction] of the way from the first of the month (midnight, local)
/// to now. It is always inside the current month and never in the future, even on the 1st.
class EarlierThisMonth extends SeedAnchor {
  const EarlierThisMonth(this.fraction) : assert(fraction >= 0 && fraction < 1);

  final double fraction;

  @override
  DateTime resolve(DateTime now) {
    final start = _wall(now, now.year, now.month, 1);
    final span = now.toUtc().difference(start).inMicroseconds;
    return start.add(Duration(microseconds: (span * fraction).floor()));
  }
}

/// [days] calendar days after today, at [hour]:[minute] on the wall clock it is given. It places a
/// task by the calendar: DaysAhead(2, hour: 20) is 8 PM the day after tomorrow, whatever time
/// of day the vault is opened, so a concert flyer's task is always two days off (spec 05, task 7.1).
class DaysAhead extends SeedAnchor {
  const DaysAhead(this.days, {this.hour = 12, this.minute = 0}) : assert(days >= 0);

  final int days;
  final int hour;
  final int minute;

  @override
  DateTime resolve(DateTime now) => _wall(now, now.year, now.month, now.day + days, hour, minute);
}

/// The anchors of the bundled Guest Vault, by card id.
abstract final class SeedAnchors {
  /// "that receipt I saved last Tuesday", and the restaurant recommendations saved this month.
  static const guestVault = <String, SeedAnchor>{
    'card_receipt': LastWeekday(DateTime.tuesday, hour: 13),
    'card_resto_pilar': EarlierThisMonth(0.2),
    'card_resto_dumpling': EarlierThisMonth(0.45),
    'card_resto_mill': EarlierThisMonth(0.7),
  };

  /// The due dates the calendar places, by action item id: the concert is two days after the day
  /// the vault is opened, at 8 PM.
  static const guestVaultActions = <String, SeedAnchor>{'task_concert': DaysAhead(2, hour: 20)};
}

/// Places memories by the calendar after the vault was moved to a new "now".
extension VaultAnchoring on VaultSnapshot {
  /// This vault with each memory of [anchors] moved to its anchored moment as seen from [now].
  ///
  /// The memory keeps its gaps: its last interaction, expiry and digestion time move with it. Its
  /// context stamp (the weekday and the time of day it was kept) is rewritten to match the new
  /// moment on the clock of the person opening the vault. A memory not in the vault is ignored.
  VaultSnapshot anchoredTo(
    DateTime now, {
    Map<String, SeedAnchor> anchors = SeedAnchors.guestVault,
    Map<String, SeedAnchor> actionAnchors = SeedAnchors.guestVaultActions,
  }) {
    if (anchors.isEmpty && actionAnchors.isEmpty) return this;
    final offset = now.timeZoneOffset;
    MemoryCard anchored(MemoryCard card, SeedAnchor anchor) {
      final at = anchor.resolve(now);
      final delta = at.difference(card.createdAt);
      final wall = at.add(offset);
      String two(int n) => n.toString().padLeft(2, '0');
      return card.copyWith(
        createdAt: at,
        lastInteractedAt: card.lastInteractedAt.add(delta),
        expiresAt: card.expiresAt?.add(delta),
        digestion: card.digestion.copyWith(updatedAt: card.digestion.updatedAt?.add(delta)),
        contextStamp: card.contextStamp.copyWith(
          dayOfWeek: DayOfWeek.values[wall.weekday - 1],
          timeOfDay: '${two(wall.hour)}:${two(wall.minute)}',
          utcOffsetMinutes: offset.inMinutes,
          // The authored zone name no longer describes the moment: the offset does.
          timezone: null,
        ),
      );
    }

    return copyWith(
      cards: [
        for (final c in cards)
          if (anchors[c.id] case final anchor?) anchored(c, anchor) else c,
      ],
      actionItems: [
        for (final a in actionItems)
          if (actionAnchors[a.id] case final anchor?)
            a.copyWith(dueDate: anchor.resolve(now), dueGranularity: DueGranularity.time)
          else
            a,
      ],
    );
  }
}
