import 'package:clock/clock.dart';

import '../model/memory_card.dart';

/// Smart Expiry policy (REQ-BRW-04, GR-03).
///
/// This is the only place that decides whether a card may be deleted. A card with
/// `expiresAt == null` is permanent and is never due, under any clock value.
abstract final class ExpiryPolicy {
  static bool isPermanent(MemoryCard card) => card.expiresAt == null;

  /// True exactly when the card has an explicit expiry at or before [now].
  static bool dueForDissolve(MemoryCard card, {DateTime? now}) {
    final expiresAt = card.expiresAt;
    if (expiresAt == null) return false;
    return !expiresAt.isAfter(now ?? clock.now());
  }

  /// The cards of [cards] that are due at [now], soonest expiry first (ties by id, so the
  /// order is stable). A permanent card is never in the list.
  static List<MemoryCard> due(Iterable<MemoryCard> cards, {DateTime? now}) {
    final at = now ?? clock.now();
    return [
      for (final card in cards)
        if (dueForDissolve(card, now: at)) card,
    ]..sort((a, b) {
      final byTime = a.expiresAt!.compareTo(b.expiresAt!);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  }

  /// The soonest `expiresAt` strictly after [now], or `null` when nothing is waiting. The
  /// sweeper sleeps until this instant.
  static DateTime? nextDeadline(Iterable<MemoryCard> cards, {DateTime? now}) {
    final at = now ?? clock.now();
    DateTime? soonest;
    for (final card in cards) {
      final expiresAt = card.expiresAt;
      if (expiresAt == null || !expiresAt.isAfter(at)) continue;
      if (soonest == null || expiresAt.isBefore(soonest)) soonest = expiresAt;
    }
    return soonest;
  }

  /// Time left before dissolving, `Duration.zero` once due, `null` if permanent.
  static Duration? remaining(MemoryCard card, {DateTime? now}) {
    final expiresAt = card.expiresAt;
    if (expiresAt == null) return null;
    final left = expiresAt.difference(now ?? clock.now());
    return left.isNegative ? Duration.zero : left;
  }
}
