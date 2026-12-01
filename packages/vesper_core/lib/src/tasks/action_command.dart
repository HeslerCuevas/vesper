import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import '../model/action_item.dart';

/// One change a person asked for on an [ActionItem] (spec 05, Requirement 1).
///
/// The card chips, the drawer and the Grimoire never edit an item themselves. They send
/// one of these through the command bus to the one pure `reduce` function, so every view
/// agrees (PBT P5).
///
/// Each tap makes a new [commandId] (a ULID, see `Ulid`). The reducer remembers the ids it
/// has applied, so a command that reaches it twice, by a double tap or a retry, takes effect
/// once.
@immutable
sealed class ActionCommand {
  const ActionCommand({required this.commandId, required this.itemId});

  /// Unique per tap; recorded in the item's `appliedCommandIds`.
  final String commandId;

  /// The item this changes.
  final String itemId;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is ActionCommand &&
      other.commandId == commandId &&
      other.itemId == itemId &&
      _sameDetails(other);

  /// Whether [other] (of the same type) carries the same details as this command.
  bool _sameDetails(ActionCommand other) => true;

  @override
  int get hashCode => Object.hash(runtimeType, commandId, itemId, _detailsHash);

  int get _detailsHash => 0;
}

/// `Mark done`.
final class Complete extends ActionCommand {
  const Complete({required super.commandId, required super.itemId});

  @override
  String toString() => 'Complete($itemId, $commandId)';
}

/// `Dismiss` ("Not a task"): the item stays in the vault and leaves every list. Its source
/// card is untouched.
final class Dismiss extends ActionCommand {
  const Dismiss({required super.commandId, required super.itemId});

  @override
  String toString() => 'Dismiss($itemId, $commandId)';
}

/// Puts a done or dismissed item back as open. It is also the compensating command behind
/// `Undo` of a `Complete` or a `Dismiss`.
final class Reopen extends ActionCommand {
  const Reopen({required super.commandId, required super.itemId});

  @override
  String toString() => 'Reopen($itemId, $commandId)';
}

/// `+1 day` and `+1 week`: the due date moves [by] later, counted from the later of the
/// current due date and now. The item reads as snoozed until the new due time.
///
/// A whole number of days moves calendar days (never 24-hour blocks), so a daylight-saving
/// change cannot move a task to the wrong day. Any other length moves exactly [by].
final class Snooze extends ActionCommand {
  const Snooze({required super.commandId, required super.itemId, required this.by});

  /// Must be longer than zero; a command with anything else changes nothing.
  final Duration by;

  @override
  bool _sameDetails(ActionCommand other) => other is Snooze && other.by == by;

  @override
  int get _detailsHash => by.hashCode;

  @override
  String toString() => 'Snooze($itemId, by: $by, $commandId)';
}

/// "Reschedule": a picked date. [to] is null to clear the date; that is how `Undo` of a
/// snooze puts back an item that had no date.
final class Reschedule extends ActionCommand {
  const Reschedule({
    required super.commandId,
    required super.itemId,
    required this.to,
    this.granularity,
  });

  /// The new due instant (UTC), or null for "no date".
  final DateTime? to;

  /// How exact [to] is. Null keeps the item's own, or `day` when it had none.
  final DueGranularity? granularity;

  @override
  bool _sameDetails(ActionCommand other) =>
      other is Reschedule && other.to == to && other.granularity == granularity;

  @override
  int get _detailsHash => Object.hash(to, granularity);

  @override
  String toString() => 'Reschedule($itemId, to: $to, $granularity, $commandId)';
}

/// Gives a goal its micro-steps, when it has none yet: the steps the compile service or the
/// local template proposed and the person accepted (spec 05, Requirement 5.3). Steps that
/// came from the crew are already on the item and need no such command.
///
/// It applies only to a pending item with no steps, so a repeated accept never doubles them.
/// At most [maxSteps] are kept, and a step with an empty title is dropped.
final class AddMicroSteps extends ActionCommand {
  const AddMicroSteps({required super.commandId, required super.itemId, required this.steps});

  /// The most steps a goal holds.
  static const int maxSteps = 5;

  final List<MicroStep> steps;

  @override
  bool _sameDetails(ActionCommand other) =>
      other is AddMicroSteps && const ListEquality<MicroStep>().equals(other.steps, steps);

  @override
  int get _detailsHash => const ListEquality<MicroStep>().hash(steps);

  @override
  String toString() => 'AddMicroSteps($itemId, ${steps.length} steps, $commandId)';
}

/// Places micro-step [stepId] of a goal in a calendar [slot], or takes it off the calendar
/// when [slot] is null.
final class ScheduleMicroStep extends ActionCommand {
  const ScheduleMicroStep({
    required super.commandId,
    required super.itemId,
    required this.stepId,
    required this.slot,
  });

  final String stepId;
  final DateTime? slot;

  @override
  bool _sameDetails(ActionCommand other) =>
      other is ScheduleMicroStep && other.stepId == stepId && other.slot == slot;

  @override
  int get _detailsHash => Object.hash(stepId, slot);

  @override
  String toString() => 'ScheduleMicroStep($itemId, $stepId, slot: $slot, $commandId)';
}

/// Ticks micro-step [stepId] off.
final class CompleteMicroStep extends ActionCommand {
  const CompleteMicroStep({required super.commandId, required super.itemId, required this.stepId});

  final String stepId;

  @override
  bool _sameDetails(ActionCommand other) => other is CompleteMicroStep && other.stepId == stepId;

  @override
  int get _detailsHash => stepId.hashCode;

  @override
  String toString() => 'CompleteMicroStep($itemId, $stepId, $commandId)';
}

/// Puts a ticked micro-step back; also the compensation of [CompleteMicroStep].
final class UncompleteMicroStep extends ActionCommand {
  const UncompleteMicroStep({
    required super.commandId,
    required super.itemId,
    required this.stepId,
  });

  final String stepId;

  @override
  bool _sameDetails(ActionCommand other) => other is UncompleteMicroStep && other.stepId == stepId;

  @override
  int get _detailsHash => stepId.hashCode;

  @override
  String toString() => 'UncompleteMicroStep($itemId, $stepId, $commandId)';
}
