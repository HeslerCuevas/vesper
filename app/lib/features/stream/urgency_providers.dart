import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../actions/action_providers.dart';
import 'card_view_model.dart';

/// The due date of a card's soonest open task, or null. Done, dismissed and undated
/// items never warm a card.
DateTime? nextOpenDue(Iterable<ActionRow> rows) {
  DateTime? soonest;
  for (final row in rows) {
    final due = row.isOpen ? row.item.dueDate : null;
    if (due != null && (soonest == null || due.isBefore(soonest))) soonest = due;
  }
  return soonest;
}

/// How urgent card [cardId] is right now: its expiry and its soonest open task, against the
/// app clock (refreshed every 30 s). Equal values do not notify, so a card repaints its
/// wash only when the level really moves.
final urgencyProvider = Provider.autoDispose.family<Urgency, String>((ref, cardId) {
  final expiresAt = ref.watch(cardViewModelProvider(cardId).select((vm) => vm?.expiresAt));
  final nextDue = ref.watch(cardActionRowsProvider(cardId).select(nextOpenDue));
  final now = ref.watch(nowProvider);
  return urgencyFor(expiresAt: expiresAt, nextDue: nextDue, now: now);
});
