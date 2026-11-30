import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../stream/card_view_model.dart' show cardIndexProvider;

/// The memories picked for Compile (spec 04, task 11.1, Requirement 9.1), in the order they were
/// picked. A memory is picked by a long press (touch), a Ctrl or Cmd click or the `X` key
/// (desktop), or with "Select thread" in the inspection view. At most [maxCompileCards] fit.
///
/// The selection is not saved: closing the app clears it. It never changes a memory.
class SelectionController extends Notifier<List<String>> {
  @override
  List<String> build() {
    // A memory that is gone (it expired, say) cannot stay picked.
    ref.listen(cardIndexProvider, (_, index) {
      if (state.isEmpty) return;
      final kept = [
        for (final id in state)
          if (index.containsKey(id)) id,
      ];
      if (kept.length != state.length) state = kept;
    });
    return const [];
  }

  bool contains(String id) => state.contains(id);

  /// Adds [id] when it is not picked, takes it out when it is. Returns false when it could not
  /// be added because [maxCompileCards] are picked already.
  bool toggle(String id) {
    if (state.contains(id)) {
      state = [
        for (final s in state)
          if (s != id) s,
      ];
      return true;
    }
    if (state.length >= maxCompileCards) return false;
    state = [...state, id];
    return true;
  }

  /// Picks every id of [ids] that is not picked yet, up to the limit.
  void addAll(Iterable<String> ids) {
    final next = [...state];
    for (final id in ids) {
      if (next.length >= maxCompileCards) break;
      if (!next.contains(id)) next.add(id);
    }
    if (next.length != state.length) state = next;
  }

  void clear() {
    if (state.isNotEmpty) state = const [];
  }

  /// "Select thread": [cardId] and every memory a Memory Thread joins it to (a link, a
  /// contradiction or a Serendipity pairing).
  Future<void> selectThread(String cardId) async {
    final db = ref.read(databaseProvider);
    final rows = await (db.select(
      db.threads,
    )..where((t) => t.aId.equals(cardId) | t.bId.equals(cardId))).get();
    if (!ref.mounted) return;
    final live = ref.read(cardIndexProvider);
    final ids = [cardId, for (final r in rows) r.aId == cardId ? r.bId : r.aId];
    addAll([
      for (final id in ids)
        if (live.containsKey(id)) id,
    ]);
  }

  /// Whether Ctrl (or Cmd on a Mac) is held, which turns a click into a pick.
  static bool get modifierHeld =>
      HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;
}

final selectionProvider = NotifierProvider<SelectionController, List<String>>(
  SelectionController.new,
);

/// Whether [id] is picked. A card watches this and nothing else, so one pick rebuilds one card.
final isSelectedProvider = Provider.family<bool, String>(
  (ref, id) => ref.watch(selectionProvider.select((s) => s.contains(id))),
);

/// Whether anything is picked: a tap then picks instead of opening.
final selectionActiveProvider = Provider<bool>(
  (ref) => ref.watch(selectionProvider.select((s) => s.isNotEmpty)),
);
