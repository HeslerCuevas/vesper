import 'dart:math' as math;

import 'package:flutter/rendering.dart';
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
    this.expanded,
    this.holdsControls = false,
    this.minTapSize = const Size.square(VesperMetrics.minTouchTarget),
    super.key,
  });

  /// The smallest area assistive technology and a finger may use to reach this control, even
  /// when the control is drawn smaller (a 32 dp icon, a 28 dp chip). It never changes layout.
  final Size minTapSize;

  final Widget Function(BuildContext context, PressState state) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final double radius;
  final FocusNode? focusNode;

  /// Reported to assistive technology for tabs and navigation items.
  final bool? selected;

  /// Reported to assistive technology for a control that folds something open or closed.
  final bool? expanded;

  /// This surface holds other controls (a card with its menu, its badge and its play chip). Their
  /// semantics are kept beside this one's name instead of being folded into it.
  final bool holdsControls;

  @override
  State<Pressable> createState() => _PressableState();
}

/// A [Semantics] node whose area is at least [minSize], centred on the widget it wraps, without
/// changing how big that widget is laid out (spec 06, task 4.2: tap targets of 48 dp).
///
/// The semantic rectangle is what a screen reader focuses and what the accessibility guidelines
/// measure. Touches in the extra margin are handed to the centre of the child, as Material's own
/// buttons do, wherever the margin is inside the parent's bounds.
class TapTargetSemantics extends Semantics {
  const TapTargetSemantics({
    required super.properties,
    required this.minSize,
    super.excludeSemantics,
    super.child,
    super.key,
  }) : super.fromProperties();

  final Size minSize;

  @override
  RenderSemanticsAnnotations createRenderObject(BuildContext context) => _RenderTapTarget(
    minSize,
    properties: properties,
    container: container,
    explicitChildNodes: explicitChildNodes,
    excludeSemantics: excludeSemantics,
    blockUserActions: blockUserActions,
    localeForSubtree: localeForSubtree,
    textDirection: Directionality.maybeOf(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderSemanticsAnnotations renderObject) {
    super.updateRenderObject(context, renderObject);
    (renderObject as _RenderTapTarget).minSize = minSize;
  }
}

class _RenderTapTarget extends RenderSemanticsAnnotations {
  _RenderTapTarget(
    this._minSize, {
    required super.properties,
    super.container,
    super.explicitChildNodes,
    super.excludeSemantics,
    super.blockUserActions,
    super.localeForSubtree,
    super.textDirection,
  });

  Size _minSize;
  Size get minSize => _minSize;
  set minSize(Size value) {
    if (value == _minSize) return;
    _minSize = value;
    markNeedsSemanticsUpdate();
  }

  Rect get _target => Rect.fromCenter(
    center: size.center(Offset.zero),
    width: math.max(size.width, _minSize.width),
    height: math.max(size.height, _minSize.height),
  );

  @override
  Rect get semanticBounds => _target;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final child = this.child;
    if (child == null || !_target.contains(position)) return false;
    final center = child.size.center(Offset.zero);
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (result, position) => child.hitTest(result, position: center),
    );
  }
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
    return TapTargetSemantics(
      minSize: widget.minTapSize,
      // With a name given, the name is the whole story: the words drawn inside would only be
      // read a second time. Without one, the control takes its name from what is drawn.
      excludeSemantics: widget.semanticLabel != null && !widget.holdsControls,
      properties: SemanticsProperties(
        button: true,
        enabled: enabled,
        focused: _focused,
        selected: widget.selected,
        expanded: widget.expanded,
        label: widget.semanticLabel,
        onTap: widget.onTap,
      ),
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
          // The surrounding semantics node already carries the tap. A second one would be a
          // separate, unlabeled "button" for a screen reader to land on.
          excludeFromSemantics: true,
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
