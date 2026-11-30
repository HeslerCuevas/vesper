import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../actions/action_providers.dart';
import '../stream/card_view_model.dart';

/// The light tick of a swipe crossing a threshold (`HapticFeedback.selectionClick`). Tests
/// replace it to count the ticks.
final selectionHapticProvider = Provider<Future<void> Function()>(
  (ref) => HapticFeedback.selectionClick,
);

/// The quick triage a person does from a card without opening it: pin, mark the first task
/// done, snooze it a day. Pin and expiry write the card; the task commands go through the one
/// `ActionItemReducer`, like every other control (spec 03, 7.1 and 7.2).
class CardTriage {
  CardTriage(this._ref);

  final Ref _ref;

  /// Whether card [id] is pinned right now.
  bool isPinned(String id) => _ref.read(cardViewModelProvider(id))?.isPinned ?? false;

  /// Pins card [id], or unpins it when it is pinned. Pinning keeps it crisp and floats it in
  /// the Pinned lane; it never changes an expiry (Requirement 4.7).
  Future<void> togglePin(String id) => setPinned(id, pinned: !isPinned(id));

  Future<void> setPinned(String id, {required bool pinned}) =>
      _ref.read(cardRepositoryProvider).setPinned(id, pinned: pinned);

  /// The first open task of card [id], or null.
  ActionRow? firstOpenTask(String id) =>
      _ref.read(cardActionRowsProvider(id)).firstWhereOrNull((row) => row.isOpen);

  /// Whether card [id] has a task `D` or `Done` can act on.
  bool hasOpenTask(String id) => firstOpenTask(id) != null;

  /// Marks the first open task of card [id] done (with the usual five seconds of `Undo`).
  /// Returns false when there is none.
  Future<bool> markFirstTaskDone(String id) async {
    final row = firstOpenTask(id);
    if (row == null) return false;
    await _ref.read(actionItemsControllerProvider.notifier).markDone(row.item);
    return true;
  }

  /// Moves the first open task of card [id] to one day later. Returns false when there is
  /// none.
  Future<bool> snoozeFirstTask(String id) async {
    final row = firstOpenTask(id);
    if (row == null) return false;
    final item = row.item;
    await _ref
        .read(actionItemsControllerProvider.notifier)
        .reschedule(
          item,
          ActionDates.plusDays(item.dueDate, item.dueGranularity, 1, now: clock.now()),
        );
    return true;
  }
}

final cardTriageProvider = Provider<CardTriage>(CardTriage.new);
