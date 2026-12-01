import 'package:clock/clock.dart';
import 'package:vesper_core/vesper_core.dart';

import 'notification_repository.dart';
import 'system_notifier.dart';

/// Keeps the stored alerts in step with the tasks and the memories (spec 05, task 4.1).
///
/// [recompute] is the whole job and is safe to run at any time and as often as wanted: it
/// plans the alerts the items and expiries call for (`NotificationPlanner`), stores them keyed
/// by `(sourceId, kind, offset)`, and hands the ones still ahead to the platform's own
/// schedule. The app runs it on start, on resume, when an item or an expiry changes, and when
/// the time zone changes, because the words ("Due tomorrow") depend on the local calendar even
/// though every instant is stored in UTC.
class NotificationScheduler {
  NotificationScheduler({
    required this._repository,
    required this._system,
    required this._loadItems,
    required this._loadCards,
  });

  final NotificationRepository _repository;
  final SystemNotifier _system;
  final Future<List<ActionItem>> Function() _loadItems;
  final Future<List<MemoryCard>> Function() _loadCards;

  Future<void> _running = Future.value();

  /// Plans and stores the alerts for [now] (the clock's time by default). Runs one at a time,
  /// so two triggers in a row cannot interleave their writes. Returns whether the stored
  /// alerts changed.
  Future<bool> recompute({DateTime? now}) {
    final job = _running.then((_) => _recompute(now ?? clock.now()));
    _running = job.then<void>((_) {}, onError: (Object _) {});
    return job;
  }

  Future<bool> _recompute(DateTime now) async {
    final items = await _loadItems();
    final cards = await _loadCards();
    final plan = NotificationPlanner.plan(items: items, cards: cards, now: now);
    final changed = await _repository.reconcile(plan, now: now);
    final upcoming = [
      for (final e in await _repository.all())
        if (e.scheduledFor.isAfter(now)) e,
    ]..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
    await _system.syncScheduled(upcoming);
    return changed;
  }

  /// Sends [sample] right now, as a stored alert (spec 05, Requirement 8: "Send a
  /// memory-attached notification now"). It takes the same path as a scheduled one: a stored
  /// row the bell lists and the toast shows, and a system alert where permission is granted.
  /// Each call makes a new alert. Returns it.
  Future<NotificationEvent> fireNow(PlannedNotification sample, {DateTime? now}) async {
    final at = (now ?? clock.now()).toUtc();
    final id = Ulid.next(at: at);
    final event = await _repository.insert(
      id: id,
      dedupeKey: 'demo:$id',
      type: sample.type,
      title: sample.title,
      contextLine: sample.contextLine,
      sourceCardId: sample.sourceCardId,
      at: at,
    );
    // The key is new each time, so the insert always stores it.
    final stored = event!;
    await _system.show(stored);
    return stored;
  }

  /// Stores an alert that somebody else made (a Memory Echo from the Seance Crew's insights
  /// file) and shows it through the system notifier, which keeps a digest inside the app. The
  /// same [dedupeKey] stores it once. Returns the alert, or null when it was already there.
  Future<NotificationEvent?> deliver({
    required String dedupeKey,
    required NotificationType type,
    required String title,
    required String contextLine,
    required String sourceCardId,
    List<String>? relatedCardIds,
    DateTime? now,
  }) async {
    final at = (now ?? clock.now()).toUtc();
    final event = await _repository.insert(
      dedupeKey: dedupeKey,
      type: type,
      title: title,
      contextLine: contextLine,
      sourceCardId: sourceCardId,
      relatedCardIds: relatedCardIds,
      at: at,
    );
    if (event != null) await _system.show(event);
    return event;
  }

  /// The alert the demo sends: the soonest open task that has a date (the seeded concert
  /// flyer's, in the Guest Vault), worded as its next alert would be; else any memory.
  /// Null when the vault holds nothing to attach an alert to.
  static PlannedNotification? sampleFor({
    required Iterable<ActionItem> items,
    required Iterable<MemoryCard> cards,
    required DateTime now,
  }) {
    final byId = {for (final c in cards) c.id: c};
    final dated = [
      for (final i in items)
        if (i.isPending && i.dueDate != null && byId.containsKey(i.sourceCardId)) i,
    ]..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    // Prefer the first item still ahead; a stale vault falls back to the earliest.
    final ahead = dated.where((i) => i.dueDate!.isAfter(now)).toList();
    final pick = (ahead.isNotEmpty ? ahead : dated).firstOrNull;
    if (pick != null) {
      final due = pick.dueDate!;
      final card = byId[pick.sourceCardId]!;
      final when = NotificationText.dueWhen(
        due,
        pick.dueGranularity,
        firesAt: due.isAfter(now) ? now : due.subtract(const Duration(hours: 24)),
      );
      return PlannedNotification(
        dedupeKey: 'demo',
        type: NotificationType.deadline,
        title: pick.title,
        contextLine: NotificationText.contextLine(when, card),
        sourceCardId: card.id,
        scheduledFor: now.toUtc(),
      );
    }
    final card = cards.firstOrNull;
    if (card == null) return null;
    final headline = (card.headline ?? '').trim();
    return PlannedNotification(
      dedupeKey: 'demo',
      type: NotificationType.deadline,
      title: headline.isEmpty ? 'A memory of yours' : headline,
      contextLine: NotificationText.contextLine('Saved for later', card),
      sourceCardId: card.id,
      scheduledFor: now.toUtc(),
    );
  }
}
