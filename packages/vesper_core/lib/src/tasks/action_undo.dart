import '../model/action_item.dart';
import 'action_command.dart';

/// `Undo` is a new command that puts things back, never a rewrite of history (spec 05,
/// design: "Undo is a compensating command").
abstract final class ActionUndo {
  /// The five seconds a person has to take a change back.
  static const Duration window = Duration(seconds: 5);

  /// The command that undoes [command], given the item as it was [before] the command, with
  /// [commandId] for the new command. Null when [command] changed nothing worth undoing.
  ///
  /// - `Complete` and `Dismiss` are undone by `Reopen`. When the item was snoozed before, it
  ///   comes back open with its later due date, which reads the same.
  /// - `Snooze` and `Reschedule` are undone by a `Reschedule` back to the earlier due date,
  ///   or to "no date".
  /// - A micro-step command is undone by its opposite.
  static ActionCommand? compensate(
    ActionItem before,
    ActionCommand command, {
    required String commandId,
  }) {
    final id = before.id;
    switch (command) {
      case Complete() || Dismiss():
        return Reopen(commandId: commandId, itemId: id);
      case Reopen():
        // Only a done item can be reopened; put it back the way it was.
        return switch (before.status) {
          ActionStatus.completed => Complete(commandId: commandId, itemId: id),
          ActionStatus.dismissed => Dismiss(commandId: commandId, itemId: id),
          _ => null,
        };
      case Snooze() || Reschedule():
        return Reschedule(
          commandId: commandId,
          itemId: id,
          to: before.dueDate,
          granularity: before.dueGranularity,
        );
      case AddMicroSteps():
        // Accepting steps is not a thing to take back with one tap: each step can be taken
        // off the calendar on its own.
        return null;
      case ScheduleMicroStep(:final stepId):
        final step = before.microSteps.where((s) => s.id == stepId).firstOrNull;
        if (step == null) return null;
        return ScheduleMicroStep(
          commandId: commandId,
          itemId: id,
          stepId: stepId,
          slot: step.scheduledSlot,
        );
      case CompleteMicroStep(:final stepId):
        return UncompleteMicroStep(commandId: commandId, itemId: id, stepId: stepId);
      case UncompleteMicroStep(:final stepId):
        return CompleteMicroStep(commandId: commandId, itemId: id, stepId: stepId);
    }
  }
}
