import 'package:clock/clock.dart';

/// How urgent a card is, as the Cursed Embers wash needs it (REQ-SPK-03, spec 03
/// Requirement 5). Urgency is carried by intensity and rhythm only, never by a second
/// hue, so the whole thing is three numbers and a flag.
class Urgency {
  const Urgency({
    required this.level,
    required this.washAlpha,
    required this.period,
    required this.active,
  });

  /// No wash at all: nothing is due soon and nothing expires.
  static const Urgency none = Urgency(
    level: 0,
    washAlpha: calmAlpha,
    period: calmPeriod,
    active: false,
  );

  /// Wash alpha when 24 hours or more remain.
  static const double calmAlpha = 0.04;

  /// Wash alpha under 2 hours, and when overdue.
  static const double urgentAlpha = 0.10;

  /// Breathing period when calm.
  static const Duration calmPeriod = Duration(milliseconds: 6000);

  /// Breathing period when urgent.
  static const Duration urgentPeriod = Duration(milliseconds: 2400);

  /// 0 when [calmAt] or more remains, 1 at [urgentAt] or less (including overdue).
  static const Duration calmAt = Duration(hours: 24);
  static const Duration urgentAt = Duration(hours: 2);

  /// An open task shows the wash once it is due within this window. A card with an
  /// expiry always shows it.
  static const Duration dueWindow = Duration(hours: 72);

  /// Intensity in [0, 1].
  final double level;

  /// Peak alpha of the terracotta wash, in [[calmAlpha], [urgentAlpha]].
  final double washAlpha;

  /// Length of one breath, in [[urgentPeriod], [calmPeriod]].
  final Duration period;

  /// Whether the card shows a wash at all.
  final bool active;

  @override
  bool operator ==(Object other) =>
      other is Urgency &&
      other.level == level &&
      other.washAlpha == washAlpha &&
      other.period == period &&
      other.active == active;

  @override
  int get hashCode => Object.hash(level, washAlpha, period, active);

  @override
  String toString() =>
      'Urgency(level: $level, alpha: $washAlpha, period: $period, active: $active)';
}

/// The urgency of a card whose expiry is [expiresAt] and whose soonest open task is due
/// at [nextDue] (either may be null), as seen at [now] (default: the injected `clock`).
///
/// `remaining = min(expiresAt, nextDue) - now`. The level is 0 with a day or more left,
/// 1 with 2 hours or less (overdue included), and a smoothstep in between, so it never
/// decreases as [now] advances and always stays in [0, 1].
///
/// The wash is [Urgency.active] when the card has an expiry, or when its next task is
/// due within [Urgency.dueWindow].
Urgency urgencyFor({DateTime? expiresAt, DateTime? nextDue, DateTime? now}) {
  final at = now ?? clock.now();
  final deadline = switch ((expiresAt, nextDue)) {
    (null, null) => null,
    (final e?, null) => e,
    (null, final d?) => d,
    (final e?, final d?) => e.isBefore(d) ? e : d,
  };
  if (deadline == null) return Urgency.none;

  final remaining = deadline.difference(at);
  final level = _levelFor(remaining);
  return Urgency(
    level: level,
    washAlpha: Urgency.calmAlpha + (Urgency.urgentAlpha - Urgency.calmAlpha) * level,
    period: Duration(
      microseconds:
          (Urgency.calmPeriod.inMicroseconds +
                  (Urgency.urgentPeriod.inMicroseconds - Urgency.calmPeriod.inMicroseconds) * level)
              .round(),
    ),
    active: expiresAt != null || (nextDue != null && remaining <= Urgency.dueWindow),
  );
}

double _levelFor(Duration remaining) {
  if (remaining <= Urgency.urgentAt) return 1.0;
  if (remaining >= Urgency.calmAt) return 0.0;
  final span = (Urgency.calmAt - Urgency.urgentAt).inMicroseconds;
  final t = (Urgency.calmAt - remaining).inMicroseconds / span;
  return (t * t * (3 - 2 * t)).clamp(0.0, 1.0);
}

/// A countdown for [remaining], never negative: overdue renders as `00:00`.
///
/// - one day or more: `2d 4h`
/// - one hour or more: `3h 12m`
/// - under an hour: `mm:ss` (`09:41`)
String formatCountdown(Duration remaining) {
  if (remaining.isNegative) return '00:00';
  final totalSeconds = remaining.inSeconds;
  if (remaining >= const Duration(days: 1)) {
    return '${remaining.inDays}d ${remaining.inHours % 24}h';
  }
  if (remaining >= const Duration(hours: 1)) {
    return '${remaining.inHours}h ${remaining.inMinutes % 60}m';
  }
  final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
