import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/actions/action_item_reducer.dart';
import '../../data/actions/action_item_repository.dart';
import '../stream/card_view_model.dart';
import 'action_text.dart';

final actionItemRepositoryProvider = Provider<ActionItemRepository>(
  (ref) => ActionItemRepository(ref.watch(databaseProvider)),
);

/// Every action item, newest change first in the database's own order.
final allActionItemsProvider = StreamProvider<List<ActionItem>>(
  (ref) => ref.watch(actionItemRepositoryProvider).watchAll(),
);

/// The one writer of action items. Spec 05 replaces this with the real reducer.
final actionItemReducerProvider = Provider<ActionItemReducer>(
  (ref) => const UnwiredActionItemReducer(),
);

/// What a person did to an item that the stored item does not show (yet).
///
/// The card controls dispatch a command and, at the same moment, record its effect here, so
/// the card and the drawer answer within one frame. When the reducer has written the same
/// state to the database, the entry is dropped and the stored item is the truth again.
@immutable
class ActionOverlay {
  const ActionOverlay({
    required this.commandId,
    required this.status,
    required this.dueDate,
    required this.granularity,
    required this.undoUntil,
    this.before,
  });

  final String commandId;
  final ActionStatus status;
  final DateTime? dueDate;
  final DueGranularity? granularity;

  /// Until when `Undo` is offered (five seconds after the command).
  final DateTime undoUntil;

  /// The overlay this one replaced, so an undo returns to exactly where the item was.
  final ActionOverlay? before;

  bool canUndo(DateTime now) => now.isBefore(undoUntil);

  /// Whether the stored [item] already shows what this says.
  bool matches(ActionItem item) => item.status == status && item.dueDate == dueDate;

  @override
  bool operator ==(Object other) =>
      other is ActionOverlay &&
      other.commandId == commandId &&
      other.status == status &&
      other.dueDate == dueDate &&
      other.granularity == granularity &&
      other.undoUntil == undoUntil;

  @override
  int get hashCode => Object.hash(commandId, status, dueDate, granularity, undoUntil);
}

/// An action item as the card and drawer show it: the stored item with a person's latest
/// change on top.
@immutable
class ActionRow {
  const ActionRow({required this.item, this.overlay});

  final ActionItem item;
  final ActionOverlay? overlay;

  bool get isOpen => item.status == ActionStatus.open;
  bool get isDone => item.status == ActionStatus.completed;
  bool get isDismissed => item.status == ActionStatus.dismissed;

  /// Whether `Undo` is still offered at [now].
  bool canUndo(DateTime now) => overlay?.canUndo(now) ?? false;

  /// Whether the drawer lists this item at [now]: open and done items always, a dismissed one
  /// only while it can still be undone.
  bool visibleAt(DateTime now) => isOpen || isDone || (isDismissed && canUndo(now));

  @override
  bool operator ==(Object other) =>
      other is ActionRow && other.item == item && other.overlay == overlay;

  @override
  int get hashCode => Object.hash(item, overlay);
}

/// Sends commands to the reducer and shows their effect at once. `Undo` is offered for five
/// seconds after a command (spec 03, Requirement 3.4).
class ActionItemsController extends Notifier<Map<String, ActionOverlay>> {
  static const undoWindow = Duration(seconds: 5);

  @override
  Map<String, ActionOverlay> build() {
    // Forget an overlay as soon as the stored item shows the same thing.
    ref.listen(allActionItemsProvider, (_, next) {
      final items = next.value;
      if (items == null || state.isEmpty) return;
      final byId = {for (final i in items) i.id: i};
      final kept = {
        for (final e in state.entries)
          if (byId[e.key] case final stored? when !e.value.matches(stored)) e.key: e.value,
      };
      if (kept.length != state.length) state = kept;
    });
    return const {};
  }

  Future<void> markDone(ActionItem shown) => _send(
    shown,
    MarkDoneCommand(commandId: ActionCommandIds.next(), itemId: shown.id),
    status: ActionStatus.completed,
  );

  Future<void> dismiss(ActionItem shown) => _send(
    shown,
    DismissCommand(commandId: ActionCommandIds.next(), itemId: shown.id),
    status: ActionStatus.dismissed,
  );

  Future<void> reschedule(ActionItem shown, Due due) => _send(
    shown,
    RescheduleCommand(
      commandId: ActionCommandIds.next(),
      itemId: shown.id,
      due: due.instant,
      granularity: due.granularity,
    ),
    status: shown.status,
    dueDate: due.instant,
    granularity: due.granularity,
  );

  /// Puts [itemId] back as it was, when its last change is less than five seconds old.
  Future<void> undo(String itemId) async {
    final last = state[itemId];
    if (last == null || !last.canUndo(clock.now())) return;
    final before = last.before;
    final restored = {...state};
    if (before == null) {
      restored.remove(itemId);
    } else {
      restored[itemId] = before;
    }
    state = restored;
    // The stored item is the truth for what it was before the first change.
    final stored = ref.read(allActionItemsProvider).value?.firstWhereOrNull((i) => i.id == itemId);
    await ref
        .read(actionItemReducerProvider)
        .dispatch(
          UndoCommand(
            commandId: ActionCommandIds.next(),
            itemId: itemId,
            undoes: last.commandId,
            status: before?.status ?? stored?.status ?? ActionStatus.open,
            dueDate: before == null ? stored?.dueDate : before.dueDate,
            granularity: before == null ? stored?.dueGranularity : before.granularity,
          ),
        );
  }

  Future<void> _send(
    ActionItem shown,
    ActionCommand command, {
    required ActionStatus status,
    DateTime? dueDate,
    DueGranularity? granularity,
  }) async {
    state = {
      ...state,
      shown.id: ActionOverlay(
        commandId: command.commandId,
        status: status,
        dueDate: dueDate ?? shown.dueDate,
        granularity: granularity ?? shown.dueGranularity,
        undoUntil: clock.now().add(undoWindow),
        before: state[shown.id],
      ),
    };
    try {
      await ref.read(actionItemReducerProvider).dispatch(command);
    } on Object {
      // The reducer refused: show the item as it was.
      final undone = {...state}..remove(shown.id);
      state = undone;
    }
  }
}

final actionItemsControllerProvider =
    NotifierProvider<ActionItemsController, Map<String, ActionOverlay>>(ActionItemsController.new);

/// Every card's action items with a person's latest changes applied, soonest first: open
/// items by due date (undated last), then done ones.
final actionRowsByCardProvider = Provider<Map<String, List<ActionRow>>>((ref) {
  final items = ref.watch(allActionItemsProvider).value ?? const <ActionItem>[];
  final overlays = ref.watch(actionItemsControllerProvider);
  final byCard = <String, List<ActionRow>>{};
  for (final stored in items) {
    final overlay = overlays[stored.id];
    final shown = overlay == null || overlay.matches(stored)
        ? stored
        : stored.copyWith(
            status: overlay.status,
            dueDate: overlay.dueDate,
            dueGranularity: overlay.granularity,
          );
    (byCard[stored.sourceCardId] ??= []).add(ActionRow(item: shown, overlay: overlay));
  }
  int order(ActionRow a, ActionRow b) {
    if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
    final da = a.item.dueDate;
    final db = b.item.dueDate;
    if (da != null && db != null) {
      final c = da.compareTo(db);
      if (c != 0) return c;
    } else if (da != null || db != null) {
      return da != null ? -1 : 1;
    }
    return a.item.createdAt.compareTo(b.item.createdAt);
  }

  for (final rows in byCard.values) {
    rows.sort(order);
  }
  return byCard;
});

/// The action items of one card.
final cardActionRowsProvider = Provider.autoDispose.family<List<ActionRow>, String>(
  (ref, cardId) => ref.watch(actionRowsByCardProvider.select((m) => m[cardId] ?? const [])),
);

/// The one quiet line a resting card carries about its open tasks or its expiry, or null.
final cardNoteProvider = Provider.autoDispose.family<String?, String>((ref, cardId) {
  final open = [
    for (final row in ref.watch(cardActionRowsProvider(cardId)))
      if (row.isOpen) row.item,
  ];
  final expiresAt = ref.watch(cardViewModelProvider(cardId).select((vm) => vm?.expiresAt));
  return cardInlineNote(open: open, expiresAt: expiresAt, now: ref.watch(nowProvider));
});
