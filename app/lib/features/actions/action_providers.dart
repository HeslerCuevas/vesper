import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/actions/action_command_bus.dart';
import '../../data/actions/action_item_repository.dart';
import '../stream/card_view_model.dart';
import 'action_text.dart';

final actionItemRepositoryProvider = Provider<ActionItemRepository>(
  (ref) => ActionItemRepository(ref.watch(databaseProvider)),
);

/// The one door every task change goes through: the card chips, the drawer and the Grimoire
/// all send their commands to this bus (spec 05, Requirement 1.1).
final actionCommandBusProvider = Provider<ActionCommandBus>(
  (ref) => ActionCommandBus(ref.watch(actionItemRepositoryProvider)),
);

/// Every stored action item with its micro-steps, re-emitted whenever one changes.
final allActionItemsProvider = StreamProvider<List<ActionItem>>(
  (ref) => ref.watch(actionItemRepositoryProvider).watchAll(),
);

/// A command sent to the bus that the stored item may not show yet.
@immutable
class PendingCommand {
  const PendingCommand(this.command, this.at);

  final ActionCommand command;

  /// When the person sent it: the `now` the reducer uses, so the optimistic result and the
  /// stored one are the same.
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is PendingCommand && other.command == command && other.at == at;

  @override
  int get hashCode => Object.hash(command, at);
}

/// `Undo`, offered for five seconds after a change: the command that takes it back, and
/// the sentence that says what happened ("Marked done").
@immutable
class UndoOffer {
  const UndoOffer({
    required this.itemId,
    required this.undoes,
    required this.compensation,
    required this.message,
    required this.until,
  });

  final String itemId;

  /// The `commandId` this takes back.
  final String undoes;

  /// The command that takes it back (`Reopen`, or a `Reschedule` to the earlier date).
  final ActionCommand compensation;
  final String message;

  /// Until when `Undo` is offered.
  final DateTime until;

  bool canUndo(DateTime now) => now.isBefore(until);

  @override
  bool operator ==(Object other) =>
      other is UndoOffer &&
      other.itemId == itemId &&
      other.undoes == undoes &&
      other.compensation == compensation &&
      other.message == message &&
      other.until == until;

  @override
  int get hashCode => Object.hash(itemId, undoes, compensation, message, until);
}

/// What a person did that the stored items do not show yet, and what they may still undo.
@immutable
class ActionOverlays {
  const ActionOverlays({this.pending = const {}, this.offers = const {}});

  /// Commands sent but not yet in the stored item, per item, oldest first.
  final Map<String, List<PendingCommand>> pending;

  /// The undo offer of each item, for the latest change only.
  final Map<String, UndoOffer> offers;

  bool get isEmpty => pending.isEmpty && offers.isEmpty;
}

/// An action item as the card, the drawer and the Grimoire show it: the stored item with a
/// person's latest commands applied on top (so a tap shows within the frame).
@immutable
class ActionRow {
  const ActionRow({required this.item, this.offer});

  final ActionItem item;
  final UndoOffer? offer;

  /// Still a task: open or snoozed.
  bool get isOpen => item.isPending;
  bool get isDone => item.status == ActionStatus.completed;
  bool get isDismissed => item.status == ActionStatus.dismissed;

  /// Whether `Undo` is still offered at [now].
  bool canUndo(DateTime now) => offer?.canUndo(now) ?? false;

  /// Whether the drawer lists this item at [now]: open and done items always, a dismissed one
  /// only while it can still be undone.
  bool visibleAt(DateTime now) => isOpen || isDone || (isDismissed && canUndo(now));

  @override
  bool operator ==(Object other) =>
      other is ActionRow && other.item == item && other.offer == offer;

  @override
  int get hashCode => Object.hash(item, offer);
}

/// Sends commands to the bus and shows their effect at once. `Undo` is offered for five
/// seconds after a change (spec 03, Requirement 3.4; spec 05, Requirement 4.2).
///
/// A command is kept here, applied on top of the stored item with the same `reduce`, until
/// the stored item holds its id. Because `reduce` is idempotent, showing it twice (once from
/// here, once from the stored item) is harmless.
class ActionItemsController extends Notifier<ActionOverlays> {
  static const undoWindow = ActionUndo.window;

  @override
  ActionOverlays build() {
    // Forget a command as soon as the stored item holds its id.
    ref.listen(allActionItemsProvider, (_, next) {
      final items = next.value;
      if (items == null || state.pending.isEmpty) return;
      final byId = {for (final i in items) i.id: i};
      final kept = <String, List<PendingCommand>>{};
      for (final MapEntry(key: id, value: list) in state.pending.entries) {
        final stored = byId[id];
        if (stored == null) continue;
        final rest = [
          for (final p in list)
            if (!stored.appliedCommandIds.contains(p.command.commandId)) p,
        ];
        if (rest.isNotEmpty) kept[id] = rest;
      }
      if (kept.length != state.pending.length ||
          kept.entries.any((e) => e.value.length != state.pending[e.key]?.length)) {
        state = ActionOverlays(pending: kept, offers: state.offers);
      }
    });
    return const ActionOverlays();
  }

  Future<void> markDone(ActionItem shown) =>
      _send(shown, Complete(commandId: ActionCommandIds.next(), itemId: shown.id));

  Future<void> dismiss(ActionItem shown) =>
      _send(shown, Dismiss(commandId: ActionCommandIds.next(), itemId: shown.id));

  Future<void> reopen(ActionItem shown) =>
      _send(shown, Reopen(commandId: ActionCommandIds.next(), itemId: shown.id));

  /// `+1 day` and `+1 week`.
  Future<void> snooze(ActionItem shown, Duration by) =>
      _send(shown, Snooze(commandId: ActionCommandIds.next(), itemId: shown.id, by: by));

  /// "Pick date".
  Future<void> reschedule(ActionItem shown, Due due) => _send(
    shown,
    Reschedule(
      commandId: ActionCommandIds.next(),
      itemId: shown.id,
      to: due.instant,
      granularity: due.granularity,
    ),
  );

  /// Any command (a micro-step command, for one). The change shows at once and `Undo` is
  /// offered when it can be taken back.
  Future<void> send(ActionItem shown, ActionCommand command) => _send(shown, command);

  /// Puts [itemId] back as it was, when its last change is less than five seconds old.
  Future<void> undo(String itemId) async {
    final offer = state.offers[itemId];
    if (offer == null || !offer.canUndo(clock.now())) return;
    final offers = {...state.offers}..remove(itemId);
    state = ActionOverlays(pending: state.pending, offers: offers);
    await _dispatch(offer.compensation);
  }

  Future<void> _send(ActionItem shown, ActionCommand command) async {
    final now = clock.now();
    final compensation = ActionUndo.compensate(shown, command, commandId: ActionCommandIds.next());
    final offers = {...state.offers};
    if (compensation == null) {
      offers.remove(shown.id);
    } else {
      final after = reduce(shown, command, now);
      offers[shown.id] = UndoOffer(
        itemId: shown.id,
        undoes: command.commandId,
        compensation: compensation,
        message: undoMessage(command, after, now: now),
        until: now.add(undoWindow),
      );
    }
    state = ActionOverlays(pending: state.pending, offers: offers);
    await _dispatch(command);
  }

  Future<void> _dispatch(ActionCommand command) async {
    final pending = {...state.pending};
    pending[command.itemId] = [...?pending[command.itemId], PendingCommand(command, clock.now())];
    state = ActionOverlays(pending: pending, offers: state.offers);
    try {
      await ref.read(actionCommandBusProvider).dispatch(command);
    } on Object {
      // The bus refused: show the item as it was.
      final rest = {...state.pending};
      final list = [
        for (final p in rest[command.itemId] ?? const <PendingCommand>[])
          if (p.command.commandId != command.commandId) p,
      ];
      if (list.isEmpty) {
        rest.remove(command.itemId);
      } else {
        rest[command.itemId] = list;
      }
      final offers = {...state.offers};
      if (offers[command.itemId]?.undoes == command.commandId) offers.remove(command.itemId);
      state = ActionOverlays(pending: rest, offers: offers);
    }
  }
}

final actionItemsControllerProvider = NotifierProvider<ActionItemsController, ActionOverlays>(
  ActionItemsController.new,
);

/// Every action item as it is shown: the stored item with a person's pending commands
/// applied through the same `reduce`. The card chips, the drawer and the Grimoire all read
/// this, so a tap in one shows in the others in the same frame.
final shownActionItemsProvider = Provider<List<ActionItem>>((ref) {
  final stored = ref.watch(allActionItemsProvider).value ?? const <ActionItem>[];
  final pending = ref.watch(actionItemsControllerProvider.select((o) => o.pending));
  if (pending.isEmpty) return stored;
  return [
    for (final item in stored)
      if (pending[item.id] case final list?)
        list.fold(item, (it, p) => reduce(it, p.command, p.at))
      else
        item,
  ];
});

/// Every card's action items with a person's latest changes applied, soonest first: open
/// items by due date (undated last), then done ones.
final actionRowsByCardProvider = Provider<Map<String, List<ActionRow>>>((ref) {
  final items = ref.watch(shownActionItemsProvider);
  final offers = ref.watch(actionItemsControllerProvider.select((o) => o.offers));
  final byCard = <String, List<ActionRow>>{};
  for (final item in items) {
    (byCard[item.sourceCardId] ??= []).add(ActionRow(item: item, offer: offers[item.id]));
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

/// The newest undo offer still open, for the Grimoire's `Undo` bar.
final latestUndoOfferProvider = Provider<UndoOffer?>((ref) {
  final offers = ref.watch(actionItemsControllerProvider.select((o) => o.offers));
  return offers.values.sorted((a, b) => b.until.compareTo(a.until)).firstOrNull;
});

/// The one quiet line a resting card carries about its open tasks or its expiry, or null.
final cardNoteProvider = Provider.autoDispose.family<String?, String>((ref, cardId) {
  final open = [
    for (final row in ref.watch(cardActionRowsProvider(cardId)))
      if (row.isOpen) row.item,
  ];
  final expiresAt = ref.watch(cardViewModelProvider(cardId).select((vm) => vm?.expiresAt));
  return cardInlineNote(open: open, expiresAt: expiresAt, now: ref.watch(nowProvider));
});
