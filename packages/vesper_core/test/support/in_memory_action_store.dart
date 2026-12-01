import 'dart:convert';

import 'package:vesper_core/vesper_core.dart';

/// What one dispatch did.
typedef Applied = ({ActionItem before, ActionItem after, bool touchedCard});

/// An in-memory `ActionItemRepository` plus `ActionCommandBus`, with the contract of the
/// app's Drift implementation (spec 05 task 1.3):
///
/// - each command is applied to the stored item with `reduce`, in one step;
/// - the item is stored as JSON, like a database row, so everything the reducer writes must
///   survive serialization (instants, the micro-step list, the bounded command-id list);
/// - when the state changes, the source card's `lastInteractedAt` is set to the command's time.
///   A command that only gets remembered (it did not apply) leaves the card alone.
class InMemoryActionStore {
  final Map<String, String> _rows = {};

  /// `cardId -> lastInteractedAt`, written when a command changes an item of that card.
  final Map<String, DateTime> lastInteractedAt = {};

  void insert(ActionItem item) => _rows[item.id] = jsonEncode(item.toJson());

  ActionItem? read(String id) {
    final row = _rows[id];
    return row == null ? null : ActionItem.fromJson(jsonDecode(row) as Map<String, dynamic>);
  }

  List<ActionItem> readAll() => [for (final id in (_rows.keys.toList()..sort())) read(id)!];

  /// Applies [command] at [now]. Null when the item does not exist.
  Applied? dispatch(ActionCommand command, DateTime now) {
    final before = read(command.itemId);
    if (before == null) return null;
    final after = reduce(before, command, now);
    var touched = false;
    if (after != before) {
      insert(after);
      if (changesActionState(before, after)) {
        lastInteractedAt[before.sourceCardId] = now.toUtc();
        touched = true;
      }
    }
    return (before: before, after: after, touchedCard: touched);
  }
}
