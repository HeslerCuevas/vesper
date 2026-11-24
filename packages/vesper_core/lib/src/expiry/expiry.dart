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

  /// Time left before dissolving, `Duration.zero` once due, `null` if permanent.
  static Duration? remaining(MemoryCard card, {DateTime? now}) {
    final expiresAt = card.expiresAt;
    if (expiresAt == null) return null;
    final left = expiresAt.difference(now ?? clock.now());
    return left.isNegative ? Duration.zero : left;
  }
}
