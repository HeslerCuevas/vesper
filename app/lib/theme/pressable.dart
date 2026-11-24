import 'package:material_ui/material_ui.dart';

import 'vesper_colors.dart';
import 'vesper_metrics.dart';

/// What a [Pressable] is doing right now, for its builder.
@immutable
class PressState {
  const PressState({this.hovered = false, this.focused = false, this.pressed = false});

  final bool hovered;

  /// Keyboard focus only: the terracotta ring never shows for mouse or touch.
  final bool focused;
  final bool pressed;
}

/// A tappable surface with a pointer cursor, hover and press state, Enter and Space
/// activation, and a visible 2 dp terracotta focus ring for keyboard users
/// (`responsive.md`, input modes). Everything interactive in the app builds on it.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.builder,
    required this.onTap,
    this.onLongPress,
    this.semanticLabel,
    this.radius = VesperMetrics.radiusControl,
    this.focusNode,
    this.selected,
    super.key,
  });

  final Widget Function(BuildContext context, PressState state) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final double radius;
  final FocusNode? focusNode;

  /// Reported to assistive technology for tabs and navigation items.
  final bool? selected;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  void _set({bool? hovered, bool? focused, bool? pressed}) {
    final h = hovered ?? _hovered;
    final f = focused ?? _focused;
    final p = pressed ?? _pressed;
    if (h == _hovered && f == _focused && p == _pressed) return;
    setState(() {
      _hovered = h;
      _focused = f;
      _pressed = p;
    });
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (v) => _set(hovered: v),
        onShowFocusHighlight: (v) => _set(focused: v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onTapDown: (_) => _set(pressed: true),
          onTapUp: (_) => _set(pressed: false),
          onTapCancel: () => _set(pressed: false),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              border: _focused
                  ? Border.all(color: VesperColors.accent, width: VesperMetrics.focusRingWidth)
                  : null,
            ),
            child: widget.builder(
              context,
              PressState(hovered: _hovered, focused: _focused, pressed: _pressed),
            ),
          ),
        ),
      ),
    );
  }
}
