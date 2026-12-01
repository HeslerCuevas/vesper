import 'package:clock/clock.dart';
import 'package:vesper_core/vesper_core.dart';

import 'action_item_repository.dart';

/// The one door every change to an action item goes through (spec 05, Requirement 1.1).
///
/// The card chips, the drawer and the Grimoire send an [ActionCommand] here, with a fresh
/// `commandId` per tap (see `ActionCommandIds`). The bus stamps it with the time and hands it
/// to the [ActionItemRepository], which reduces and writes it in one transaction. Both
/// surfaces read the same stored items, so they never disagree.
class ActionCommandBus {
  ActionCommandBus(this._repository);

  final ActionItemRepository _repository;

  /// Applies [command] now. Completes when the change is stored; null when the item no
  /// longer exists. Errors from the database reach the caller, who shows the item as it was.
  Future<ApplyResult?> dispatch(ActionCommand command) =>
      _repository.apply(command, now: clock.now());
}

/// Command ids for taps: a ULID each, unique and sorted by time even for two taps in the
/// same millisecond.
abstract final class ActionCommandIds {
  static String next() => Ulid.next();
}
