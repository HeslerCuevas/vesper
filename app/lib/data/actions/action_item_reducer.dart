import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:vesper_core/vesper_core.dart';

/// A change a person asked for on an action item (spec 03, task 4.2).
///
/// The card controls and the Grimoire never edit an item themselves. They send a command
/// to the one [ActionItemReducer], so both always agree (spec 05, PBT P5). Each command has
/// an id so the reducer can apply it exactly once even if it is delivered twice.
@immutable
sealed class ActionCommand {
  const ActionCommand({required this.commandId, required this.itemId});

  /// Unique per command; the reducer records it in the item's `appliedCommandIds`.
  final String commandId;
  final String itemId;
}

/// `Mark done`.
class MarkDoneCommand extends ActionCommand {
  const MarkDoneCommand({required super.commandId, required super.itemId});
}

/// `Dismiss`: the item stays in the vault as dismissed and leaves every list.
class DismissCommand extends ActionCommand {
  const DismissCommand({required super.commandId, required super.itemId});
}

/// `+1 day`, `+1 week` or "Pick date": a new due date.
class RescheduleCommand extends ActionCommand {
  const RescheduleCommand({
    required super.commandId,
    required super.itemId,
    required this.due,
    required this.granularity,
  });

  /// The new due date, in UTC.
  final DateTime due;
  final DueGranularity granularity;
}

/// `Undo` within five seconds: puts the item back as it was before [undoes].
///
/// It carries the item's earlier state, so a reducer needs no history to apply it.
class UndoCommand extends ActionCommand {
  const UndoCommand({
    required super.commandId,
    required super.itemId,
    required this.undoes,
    required this.status,
    this.dueDate,
    this.granularity,
  });

  /// The `commandId` this undoes.
  final String undoes;
  final ActionStatus status;
  final DateTime? dueDate;
  final DueGranularity? granularity;
}

/// The single writer of action items. The interface is fixed here so the card, the drawer
/// and the Grimoire can be wired to it; the real implementation (idempotent through
/// `appliedCommandIds`, PBT P5) lands in spec 05 task 1.
abstract interface class ActionItemReducer {
  /// Applies [command] to the stored item. Applying the same command twice changes nothing
  /// the second time.
  Future<void> dispatch(ActionCommand command);
}

/// Stands in until spec 05 provides the reducer: accepts every command and stores nothing.
///
/// The card controls keep what a person did visible for the session (see
/// `ActionItemsController`), so the interface can be used and tested before the reducer
/// exists. Replace this provider's value with the real reducer to persist the changes.
class UnwiredActionItemReducer implements ActionItemReducer {
  const UnwiredActionItemReducer();

  @override
  Future<void> dispatch(ActionCommand command) async {}
}

/// Command ids that cannot collide within a run: the time and a counter.
abstract final class ActionCommandIds {
  static int _counter = 0;

  static String next() => 'cmd_${clock.now().microsecondsSinceEpoch}_${_counter++}';
}
