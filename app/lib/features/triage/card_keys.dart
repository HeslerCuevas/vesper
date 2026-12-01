import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../compile/selection_controller.dart';
import '../expiry/expiry_controls.dart';
import 'triage_actions.dart';

/// Whether keyboard focus is inside a text field (the capture bar, the inline headline or tag
/// editor). Single-letter shortcuts must never fire there: the key is a letter being typed.
bool focusIsInTextField() {
  final focus = FocusManager.instance.primaryFocus;
  final context = focus?.context;
  if (context == null) return false;
  return context.widget is EditableText ||
      context.findAncestorWidgetOfExactType<EditableText>() != null;
}

/// Keyboard triage for one card (spec 03, task 7.2, Requirement 8.2): with the card focused,
/// `Enter` opens it, `P` pins or unpins it, `D` marks its first task done and `E` opens the
/// expiry presets.
///
/// The keys only act when keyboard focus is on the card (or something in it), never while a
/// text field has focus, and never with Ctrl, Alt or Cmd held (those belong to the browser
/// and the app). `D` does nothing on a card without an open task.
class CardKeys extends ConsumerWidget {
  const CardKeys({required this.cardId, required this.onOpen, required this.child, super.key});

  final String cardId;
  final VoidCallback onOpen;
  final Widget child;

  KeyEventResult _onKey(BuildContext context, WidgetRef ref, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (focusIsInTextField()) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        keyboard.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final triage = ref.read(cardTriageProvider);
    // `X` picks or drops the focused card for Compile (spec 04, task 11.1). A text field with
    // focus, or a held modifier, never gets here: the check above already ignored the key.
    if (key == LogicalKeyboardKey.keyX) {
      ref.read(selectionProvider.notifier).toggle(cardId);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      onOpen();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyP) {
      triage.togglePin(cardId);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyD) {
      if (!triage.hasOpenTask(cardId)) return KeyEventResult.ignored;
      triage.markFirstTaskDone(cardId);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyE) {
      showExpiryMenu(context, ref, cardId);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Focus(
    // Not a stop on the Tab order: the card's own Pressable is. This only listens to the keys
    // that bubble up from it.
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: (node, event) => _onKey(node.context ?? context, ref, event),
    child: child,
  );
}
