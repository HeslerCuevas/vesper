import 'package:vesper_core/vesper_core.dart';

/// Thrown when something tries to delete a card with no expiry (mirrors the app's
/// `PermanentCardDeletionError`).
class PermanentDeletion extends StateError {
  PermanentDeletion(String id) : super('Card "$id" is permanent');
}

/// Thrown when an expiring card is deleted before its time.
class NotYetExpired extends StateError {
  NotYetExpired(String id) : super('Card "$id" has not expired');
}

/// One entry of the deletion log: what the card looked like at the moment it was deleted.
typedef DeletionRecord = ({String id, DateTime? expiresAt, DateTime at});

/// An in-memory vault with the same deletion contract as the app's `CardRepository`:
/// [deleteExpiredCard] is the only way a card leaves, it refuses permanent and
/// not-yet-expired cards, it is idempotent for a card that is already gone, and it
/// cascades to everything that points at the card (threads, action items, dossier
/// mentions, notifications), like the database's `ON DELETE CASCADE`.
///
/// Spec 03 PBT P3 runs against this model of the repository, because the property is about
/// the *policy* (`ExpiryPolicy`) and the cascade rules, not about SQLite.
class InMemoryVault {
  final Map<String, MemoryCard> cards = {};

  /// `threadId -> (a, b)`.
  final Map<String, (String, String)> threads = {};

  /// `actionItemId -> sourceCardId`.
  final Map<String, String> actionItems = {};

  /// `mentionId -> cardId`.
  final Map<String, String> mentions = {};

  /// `notificationId -> sourceCardId`.
  final Map<String, String> notifications = {};

  /// Every successful deletion, in order.
  final List<DeletionRecord> deletions = [];

  static MemoryCard newCard(String id, {required DateTime now, DateTime? expiresAt}) => MemoryCard(
    id: id,
    createdAt: now,
    lastInteractedAt: now,
    rawInputs: [RawInput(id: '${id}_r0', kind: Modality.text, order: 0, text: 'Note $id')],
    modalities: const [Modality.text],
    digestion: const Digestion(status: DigestionStatus.indexed),
    headline: 'Card $id',
    contextStamp: const ContextStamp(
      dayOfWeek: DayOfWeek.mon,
      timeOfDay: '20:12',
      utcOffsetMinutes: 0,
    ),
    expiresAt: expiresAt,
  );

  /// Stores [card] with one action item, one dossier mention and one notification, and a
  /// thread to [linkedTo] when that card is still here.
  void add(MemoryCard card, {String? linkedTo}) {
    cards[card.id] = card;
    actionItems['${card.id}_a'] = card.id;
    mentions['${card.id}_m'] = card.id;
    notifications['${card.id}_n'] = card.id;
    if (linkedTo != null && cards.containsKey(linkedTo) && linkedTo != card.id) {
      threads['${card.id}_t_$linkedTo'] = (card.id, linkedTo);
    }
  }

  void update(String id, MemoryCard Function(MemoryCard card) change) {
    final card = cards[id];
    if (card != null) cards[id] = change(card);
  }

  /// THE deletion path. Returns false when the card is already gone.
  bool deleteExpiredCard(String id, DateTime now) {
    final card = cards[id];
    if (card == null) return false;
    if (ExpiryPolicy.isPermanent(card)) throw PermanentDeletion(id);
    if (!ExpiryPolicy.dueForDissolve(card, now: now)) throw NotYetExpired(id);
    deletions.add((id: id, expiresAt: card.expiresAt, at: now));
    cards.remove(id);
    threads.removeWhere((_, ends) => ends.$1 == id || ends.$2 == id);
    actionItems.removeWhere((_, source) => source == id);
    mentions.removeWhere((_, cardId) => cardId == id);
    notifications.removeWhere((_, source) => source == id);
    return true;
  }

  /// A sweep like the app's `ExpirySweeper`: every due card, soonest first, each through
  /// [deleteExpiredCard]. Returns the ids it deleted.
  List<String> sweep(DateTime now) {
    final deleted = <String>[];
    for (final card in ExpiryPolicy.due(cards.values, now: now)) {
      if (deleteExpiredCard(card.id, now)) deleted.add(card.id);
    }
    return deleted;
  }

  /// Every reference that points at a card which is not here. Always empty if the cascade
  /// is right.
  List<String> danglingReferences() => [
    for (final e in threads.entries)
      if (!cards.containsKey(e.value.$1) || !cards.containsKey(e.value.$2)) 'thread ${e.key}',
    for (final e in actionItems.entries)
      if (!cards.containsKey(e.value)) 'action item ${e.key}',
    for (final e in mentions.entries)
      if (!cards.containsKey(e.value)) 'mention ${e.key}',
    for (final e in notifications.entries)
      if (!cards.containsKey(e.value)) 'notification ${e.key}',
  ];
}
