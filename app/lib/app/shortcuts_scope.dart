import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'router.dart';
import 'sections.dart';
import 'summon_palette.dart';

/// Global keyboard shortcuts (`responsive.md`): `Ctrl/Cmd + K` summons the palette,
/// `/` focuses search, `N` focuses capture, `Esc` closes the detail, and `G` then a
/// letter jumps between sections. Single-key shortcuts never fire while typing.
class ShortcutsScope extends ConsumerStatefulWidget {
  const ShortcutsScope({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ShortcutsScope> createState() => _ShortcutsScopeState();
}

class _ShortcutsScopeState extends ConsumerState<ShortcutsScope> {
  bool _awaitingChord = false;
  Timer? _chordTimer;

  @override
  void dispose() {
    _chordTimer?.cancel();
    super.dispose();
  }

  bool get _isTyping =>
      FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>() !=
      null;

  void _go(String path) => ref.read(routerProvider).go(path);

  void _focusAfterNavigation(FocusNode node) {
    _go(VesperSections.stream.path);
    WidgetsBinding.instance.addPostFrameCallback((_) => node.requestFocus());
  }

  void _openPalette() {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    SummonPalette.show(
      context,
      SummonPalette.defaultCommands(
        goTo: _go,
        quickCapture: () => _focusAfterNavigation(ref.read(captureFocusNodeProvider)),
      ),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    final modifier = keyboard.isControlPressed || keyboard.isMetaPressed;

    if (modifier && event.logicalKey == LogicalKeyboardKey.keyK) {
      _openPalette();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (ref.read(selectedCardIdProvider) != null) {
        ref.read(selectedCardIdProvider.notifier).select(null);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (_isTyping || modifier || keyboard.isAltPressed) return KeyEventResult.ignored;

    final character = event.character?.toLowerCase();
    if (character == null) return KeyEventResult.ignored;

    if (_awaitingChord) {
      _awaitingChord = false;
      _chordTimer?.cancel();
      for (final section in VesperSections.all) {
        if (section.chord == character) {
          _go(section.path);
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    }
    switch (character) {
      case '/':
        _focusAfterNavigation(ref.read(searchFocusNodeProvider));
        return KeyEventResult.handled;
      case 'n':
        _focusAfterNavigation(ref.read(captureFocusNodeProvider));
        return KeyEventResult.handled;
      case 'g':
        _awaitingChord = true;
        _chordTimer?.cancel();
        _chordTimer = Timer(const Duration(milliseconds: 1500), () => _awaitingChord = false);
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) =>
      Focus(autofocus: true, canRequestFocus: false, onKeyEvent: _onKey, child: widget.child);
}
