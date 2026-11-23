import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/motion.dart';
import '../theme/vesper_colors.dart';
import '../theme/vesper_metrics.dart';

/// Where the lantern is: the pointer position and which card a long press lit.
///
/// Cards listen to this directly (the render object repaints, nothing rebuilds), so a
/// moving pointer costs a repaint of the visible mist layers and no widget builds.
class LanternController extends ChangeNotifier {
  Offset? _pointer;
  PointerDeviceKind? _lastKind;
  String? _pressedCardId;

  /// The pointer in global coordinates, or `null` when it is outside the stream, is a
  /// touch, or motion is reduced.
  Offset? get pointer => _pointer;

  /// A long press on a touch device lights this card until the next touch elsewhere.
  String? get pressedCardId => _pressedCardId;

  /// Touch devices have no hover, so the reading band stands in for the lantern.
  bool get isTouchMode => switch (_lastKind) {
    PointerDeviceKind.touch => true,
    null => switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => true,
      _ => false,
    },
    _ => false,
  };

  void movePointer(Offset? position, PointerDeviceKind kind) {
    final kindChanged = _lastKind != kind;
    _lastKind = kind;
    final next = kind == PointerDeviceKind.touch ? null : position;
    if (next == _pointer && !kindChanged) return;
    _pointer = next;
    notifyListeners();
  }

  void pressCard(String? id) {
    if (_pressedCardId == id) return;
    _pressedCardId = id;
    notifyListeners();
  }
}

/// Publishes the [LanternController] to the cards below.
class LanternScope extends InheritedWidget {
  const LanternScope({required this.controller, required super.child, super.key});

  final LanternController controller;

  static LanternController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<LanternScope>()?.controller;

  @override
  bool updateShouldNotify(LanternScope oldWidget) => controller != oldWidget.controller;
}

/// Wraps the stream: follows the pointer, paints a faint alabaster glow behind the
/// cards (visible in the gaps) and tells every card where the lantern is.
///
/// Under reduced motion nothing follows the pointer; hover and focus still restore a
/// card to full clarity, instantly.
class LanternLayer extends ConsumerStatefulWidget {
  const LanternLayer({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LanternLayer> createState() => _LanternLayerState();
}

class _LanternLayerState extends ConsumerState<LanternLayer> {
  final _controller = LanternController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    if (ref.read(motionPolicyProvider).isReduced) {
      _controller.movePointer(null, event.kind);
      return;
    }
    _controller.movePointer(event.position, event.kind);
  }

  @override
  Widget build(BuildContext context) => LanternScope(
    controller: _controller,
    child: MouseRegion(
      onExit: (e) => _controller.movePointer(null, e.kind),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerHover: _onPointer,
        onPointerMove: _onPointer,
        onPointerDown: (e) {
          _onPointer(e);
          // A new touch ends the previous long-press light.
          _controller.pressCard(null);
        },
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _GlowPainter(_controller, context)),
                ),
              ),
            ),
            widget.child,
          ],
        ),
      ),
    ),
  );
}

/// The ambient glow behind the cards: alabaster at 6%, radius 160.
class _GlowPainter extends CustomPainter {
  _GlowPainter(this.controller, this.context) : super(repaint: controller);

  final LanternController controller;
  final BuildContext context;

  @override
  void paint(Canvas canvas, Size size) {
    final global = controller.pointer;
    if (global == null) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    final local = box.globalToLocal(global);
    paintLanternGlow(canvas, local);
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.controller != controller;
}

/// Paints the lantern light centered on [center]: a radial alabaster glow at
/// [VesperMetrics.lanternOpacity] that fades to nothing at [VesperMetrics.lanternRadius].
void paintLanternGlow(Canvas canvas, Offset center) {
  const radius = VesperMetrics.lanternRadius;
  final paint = Paint()
    ..shader = RadialGradient(
      colors: [
        VesperColors.textPrimary.withValues(alpha: VesperMetrics.lanternOpacity),
        VesperColors.textPrimary.withValues(alpha: 0),
      ],
    ).createShader(Rect.fromCircle(center: center, radius: radius));
  canvas.drawCircle(center, radius, paint);
}

/// Tells its builder whether this card sits in the reading band, the strip around the
/// vertical center of the viewport that lights one card at a time on touch devices.
class ReadingBand extends StatefulWidget {
  const ReadingBand({required this.builder, this.halfHeight = 24, super.key});

  final Widget Function(BuildContext context, bool inBand) builder;

  /// Half the height of the band, in dp.
  final double halfHeight;

  @override
  State<ReadingBand> createState() => _ReadingBandState();
}

class _ReadingBandState extends State<ReadingBand> {
  ScrollPosition? _position;
  LanternController? _lantern;
  bool _inBand = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_measure);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_measure);
    _lantern?.removeListener(_measure);
    _lantern = LanternScope.maybeOf(context);
    _lantern?.addListener(_measure);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _position?.removeListener(_measure);
    _lantern?.removeListener(_measure);
    super.dispose();
  }

  void _measure() {
    if (!mounted) return;
    final lantern = _lantern;
    var inBand = false;
    if (lantern != null && lantern.isTouchMode) {
      final box = context.findRenderObject();
      final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
      if (box is RenderBox && box.hasSize && viewport is RenderBox && viewport.hasSize) {
        final centerY = viewport.localToGlobal(Offset(0, viewport.size.height / 2)).dy;
        final top = box.localToGlobal(Offset.zero).dy;
        final bottom = top + box.size.height;
        inBand = top <= centerY + widget.halfHeight && bottom >= centerY - widget.halfHeight;
      }
    }
    if (inBand != _inBand) setState(() => _inBand = inBand);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _inBand);
}
