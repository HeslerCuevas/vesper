import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';

/// What one command did to its item.
class ApplyResult {
  const ApplyResult({required this.before, required this.after, required this.touchedCard});

  final ActionItem before;
  final ActionItem after;

  /// The state changed, so the source card's `lastInteractedAt` was set (Requirement 1.6).
  final bool touchedCard;

  /// Whether anything was written: a state change, or the command id being remembered.
  bool get wrote => after != before;
}

/// Reads and writes action items (to-dos, reminders, goals) with their micro-steps.
///
/// Writing happens only through [apply], which runs the pure `reduce` from `vesper_core` on
/// the stored item inside ONE transaction, so the item, its micro-steps and the source
/// card's `lastInteractedAt` change together or not at all (spec 05, Requirements 1.1, 1.6).
/// The card chips, the drawer and the Grimoire all reach it through the `ActionCommandBus`.
class ActionItemRepository {
  ActionItemRepository(this._db);

  final VesperDatabase _db;

  /// Every action item with its micro-steps, re-emitted whenever one changes. Items are few
  /// (tens), so one stream feeds every card, the drawer and the Grimoire.
  Stream<List<ActionItem>> watchAll() {
    final query =
        _db.select(_db.actionItems).join([
          leftOuterJoin(_db.microSteps, _db.microSteps.actionItemId.equalsExp(_db.actionItems.id)),
        ])..orderBy([
          OrderingTerm.asc(_db.actionItems.createdAt),
          OrderingTerm.asc(_db.actionItems.id),
          OrderingTerm.asc(_db.microSteps.ord),
        ]);
    return query.watch().map((rows) {
      final items = <String, ActionItemRow>{};
      final steps = <String, List<MicroStepRow>>{};
      for (final row in rows) {
        final item = row.readTable(_db.actionItems);
        items[item.id] = item;
        final step = row.readTableOrNull(_db.microSteps);
        if (step != null) (steps[item.id] ??= []).add(step);
      }
      return [for (final item in items.values) fromRow(item, steps[item.id] ?? const [])];
    });
  }

  /// One item with its micro-steps, or null.
  Future<ActionItem?> byId(String id) async {
    final row = await (_db.select(
      _db.actionItems,
    )..where((a) => a.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final steps =
        await (_db.select(_db.microSteps)
              ..where((s) => s.actionItemId.equals(id))
              ..orderBy([(s) => OrderingTerm.asc(s.ord)]))
            .get();
    return fromRow(row, steps);
  }

  /// Applies [command] at [now]: reduces the stored item and writes the result, and touches
  /// the source card when the state changed, all in one transaction. Null when the item is
  /// gone.
  ///
  /// A command whose id the item already holds writes nothing. One that does not apply to
  /// the item's state (a snooze of a dismissed task) only has its id remembered, so it can
  /// never take effect later, and the card is left alone.
  Future<ApplyResult?> apply(ActionCommand command, {required DateTime now}) =>
      _db.transaction(() async {
        final before = await byId(command.itemId);
        if (before == null) return null;
        final after = reduce(before, command, now);
        if (after == before) return ApplyResult(before: before, after: after, touchedCard: false);
        await _write(before, after);
        final touched = changesActionState(before, after);
        if (touched) {
          await (_db.update(_db.cards)..where((c) => c.id.equals(before.sourceCardId))).write(
            CardsCompanion(lastInteractedAt: Value(now.toUtc())),
          );
        }
        return ApplyResult(before: before, after: after, touchedCard: touched);
      });

  Future<void> _write(ActionItem before, ActionItem after) async {
    await (_db.update(_db.actionItems)..where((a) => a.id.equals(after.id))).write(
      ActionItemsCompanion(
        dueDate: Value(after.dueDate),
        dueGranularity: Value(after.dueGranularity?.name),
        status: Value(after.status.name),
        snoozedUntil: Value(after.snoozedUntil),
        completedAt: Value(after.completedAt),
        appliedCommandIds: Value(after.appliedCommandIds),
        updatedAt: Value(after.updatedAt),
      ),
    );
    final was = {for (final s in before.microSteps) s.id: s};
    for (final (index, step) in after.microSteps.indexed) {
      final old = was[step.id];
      if (old == step) continue;
      if (old == null) {
        // Steps the person accepted from a proposal (`AddMicroSteps`).
        await _db
            .into(_db.microSteps)
            .insert(
              MicroStepsCompanion.insert(
                id: step.id,
                actionItemId: after.id,
                ord: index,
                title: step.title,
                minutes: Value(step.estimatedMinutes),
                slotStart: Value(step.scheduledSlot),
                completed: Value(step.completed),
              ),
            );
        continue;
      }
      await (_db.update(_db.microSteps)..where((s) => s.id.equals(step.id))).write(
        MicroStepsCompanion(slotStart: Value(step.scheduledSlot), completed: Value(step.completed)),
      );
    }
  }

  /// A task the person typed in the Grimoire ("Add task"): an item of origin `user`,
  /// attached to [cardId], the note it was written in. [due] is optional.
  Future<ActionItem> addUserTask({
    required String cardId,
    required String title,
    required DateTime now,
    DateTime? due,
    DueGranularity? granularity,
  }) async {
    final at = now.toUtc();
    final id = Ulid.next(at: at);
    await _db
        .into(_db.actionItems)
        .insert(
          ActionItemsCompanion.insert(
            id: id,
            sourceCardId: cardId,
            title: title,
            dueDate: Value(due?.toUtc()),
            dueGranularity: Value(due == null ? null : (granularity ?? DueGranularity.day).name),
            status: ActionStatus.open.name,
            origin: ActionOrigin.user.name,
            appliedCommandIds: const [],
            createdAt: at,
            updatedAt: at,
          ),
        );
    return (await byId(id))!;
  }

  /// Like [addUserTask], but only when the card has no task yet. The Scribe may already have
  /// found the task in the note a person typed; then nothing is added and null is returned.
  Future<ActionItem?> addUserTaskIfNone({
    required String cardId,
    required String title,
    required DateTime now,
  }) => _db.transaction(() async {
    final existing = await (_db.select(
      _db.actionItems,
    )..where((a) => a.sourceCardId.equals(cardId))).get();
    if (existing.isNotEmpty) return null;
    return addUserTask(cardId: cardId, title: title, now: now);
  });

  static ActionItem fromRow(ActionItemRow row, [List<MicroStepRow> steps = const []]) => ActionItem(
    id: row.id,
    sourceCardId: row.sourceCardId,
    title: row.title,
    contextSnippet: row.contextSnippet,
    dueDate: row.dueDate,
    dueGranularity: row.dueGranularity == null
        ? null
        : DueGranularity.values.asNameMap()[row.dueGranularity],
    status: ActionStatus.values.asNameMap()[row.status] ?? ActionStatus.open,
    snoozedUntil: row.snoozedUntil,
    completedAt: row.completedAt,
    isGoal: row.isGoal,
    microSteps: [
      for (final s in steps)
        MicroStep(
          id: s.id,
          title: s.title,
          estimatedMinutes: s.minutes,
          scheduledSlot: s.slotStart,
          completed: s.completed,
        ),
    ],
    origin: ActionOrigin.values.asNameMap()[row.origin] ?? ActionOrigin.scribe,
    appliedCommandIds: row.appliedCommandIds,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
