import '../model/action_item.dart';
import '../model/memory_card.dart';
import '../model/memory_thread.dart';
import '../model/notification_event.dart';
import '../model/person_dossier.dart';
import 'vault_snapshot.dart';

/// Moves a whole vault in time (spec 01 Requirement 6.3).
///
/// Every timestamp shifts by the same amount, so the vault looks as it did when it was
/// authored, relative to a new "now": a card from 3 days ago is still 3 days old, a
/// deadline tomorrow is still tomorrow, a note that expired in 8 minutes still has
/// 8 minutes left.
extension VaultRebase on VaultSnapshot {
  /// This vault with `generatedAt` moved to [now] and everything else moved with it.
  VaultSnapshot rebasedTo(DateTime now) {
    final target = now.toUtc();
    final delta = target.difference(generatedAt);
    DateTime shift(DateTime t) => t.add(delta);
    DateTime? shiftOpt(DateTime? t) => t == null ? null : shift(t);

    MemoryCard card(MemoryCard c) => c.copyWith(
      createdAt: shift(c.createdAt),
      lastInteractedAt: shift(c.lastInteractedAt),
      expiresAt: shiftOpt(c.expiresAt),
      digestion: c.digestion.copyWith(updatedAt: shiftOpt(c.digestion.updatedAt)),
    );

    MemoryThread thread(MemoryThread t) => t.copyWith(
      createdAt: shift(t.createdAt),
      resolution: t.resolution?.copyWith(at: shift(t.resolution!.at)),
    );

    ActionItem action(ActionItem a) => a.copyWith(
      dueDate: shiftOpt(a.dueDate),
      snoozedUntil: shiftOpt(a.snoozedUntil),
      completedAt: shiftOpt(a.completedAt),
      createdAt: shift(a.createdAt),
      updatedAt: shift(a.updatedAt),
      microSteps: [
        for (final s in a.microSteps) s.copyWith(scheduledSlot: shiftOpt(s.scheduledSlot)),
      ],
    );

    PersonDossier dossier(PersonDossier d) => d.copyWith(lastUpdatedAt: shift(d.lastUpdatedAt));

    NotificationEvent notification(NotificationEvent n) =>
        n.copyWith(scheduledFor: shift(n.scheduledFor));

    return copyWith(
      generatedAt: target,
      cards: [for (final c in cards) card(c)],
      threads: [for (final t in threads) thread(t)],
      actionItems: [for (final a in actionItems) action(a)],
      dossiers: [for (final d in dossiers) dossier(d)],
      notifications: [for (final n in notifications) notification(n)],
    );
  }
}
