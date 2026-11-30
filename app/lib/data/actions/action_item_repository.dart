import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';

/// Reads action items (to-dos, reminders, goals). Writing them is the job of the reducer
/// (spec 05); until then only the digest applier inserts them.
class ActionItemRepository {
  ActionItemRepository(this._db);

  final VesperDatabase _db;

  /// Every action item, re-emitted whenever one changes. Items are few (tens), so one
  /// stream feeds every card and the drawer.
  Stream<List<ActionItem>> watchAll() =>
      _db.select(_db.actionItems).watch().map((rows) => [for (final row in rows) fromRow(row)]);

  static ActionItem fromRow(ActionItemRow row) => ActionItem(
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
    origin: ActionOrigin.values.asNameMap()[row.origin] ?? ActionOrigin.scribe,
    appliedCommandIds: row.appliedCommandIds,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
