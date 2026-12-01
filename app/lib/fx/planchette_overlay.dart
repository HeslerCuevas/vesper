import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/motion.dart';
import '../theme/vesper_colors.dart';
import 'result_rect_registry.dart';

/// Where the Planchette is at one moment of its glide.
class PlanchetteFrame {
  const PlanchetteFrame({
    required this.from,
    required this.to,
    required this.progress,
    required this.locked,
    required this.opacity,
  });

  /// Indices into the list of targets.
  final int from;
  final int to;

  /// How far along the hop from [from] to [to], 0 to 1, with the spring's small overshoot.
  final double progress;

  /// Resting on a result: the terracotta dot is lit.
  final bool locked;

  /// Fades in over the first moments.
  final double opacity;
}

/// The timing of the Planchette (design-system.md, "Motion"): it rests on result 1, glides to
/// result 2 and then result 3, each hop 420 ms on a spring with damping 0.8, and returns to
/// result 1, where it stays. With fewer results it visits the ones there are. It locks on, and
/// lights its dot, whenever it is at rest on a result.
class PlanchetteTimeline {
  const PlanchetteTimeline(this.stops);

  /// How many results it visits, 1 to 3.
  final int stops;

  static const hop = Duration(milliseconds: 420);
  static const fadeIn = Duration(milliseconds: 160);

  /// Hops: 1 to 2, 2 to 3, and 3 back to 1. One result means no glide at all.
  int get hops => stops <= 1 ? 0 : stops;

  Duration get total => hop * hops;

  /// Index of the target at the end of hop [n] (0-based): 1, 2, then back to 0.
  int targetAfter(int n) => (n + 1) % stops;

  static final _spring = SpringDescription.withDampingRatio(mass: 1, stiffness: 140, ratio: 0.8);

  /// Spring progress for a hop that is [u] (0 to 1) of the way through its time. Reaches
  /// exactly 1 at the end.
  static double springProgress(double u) {
    if (u <= 0) return 0;
    if (u >= 1) return 1;
    return SpringSimulation(_spring, 0, 1, 0).x(u * hop.inMicroseconds / 1e6);
  }

  PlanchetteFrame frameAt(Duration elapsed) {
    final opacity = (elapsed.inMicroseconds / fadeIn.inMicroseconds).clamp(0.0, 1.0);
    if (hops == 0 || elapsed >= total) {
      return PlanchetteFrame(from: 0, to: 0, progress: 1, locked: true, opacity: opacity);
    }
    final n = (elapsed.inMicroseconds ~/ hop.inMicroseconds).clamp(0, hops - 1);
    final into = elapsed - hop * n;
    final u = into.inMicroseconds / hop.inMicroseconds;
    final from = n == 0 ? 0 : targetAfter(n - 1);
    final to = targetAfter(n);
    // Resting at either end of a hop: the dot is lit. In between it goes out.
    final locked = u < 0.12 || u > 0.88;
    return PlanchetteFrame(
      from: from,
      to: to,
      progress: springProgress(u),
      locked: locked,
      opacity: opacity,
    );
  }
}

/// The Séance Planchette (spec 04, task 4.1): a thin stone ring that glides across the top
/// three results and locks onto them with a small terracotta dot.
///
/// Drawn in the margin of a card's top edge, where no text is. No lens, gradient, glow or
/// blur: a 1.5 dp `textSecondary` ring, a short pointer tip, and the dot. While motion is
/// reduced it simply rests on the first result.
class PlanchetteOverlay extends ConsumerStatefulWidget {
  const PlanchetteOverlay({required this.targets, this.generation = 0, super.key});

  /// The best results, best first. At most three are used.
  final List<String> targets;

  /// Bumped for each new search, so the same top results glide again for a new query.
  final int generation;

  /// The ring's radius and the tip's length, in dp.
  static const double ringRadius = 6;
  static const double tipLength = 6;
  static const double strokeWidth = 1.5;

  /// Where on a card's top edge the ring rests: this far in from the left edge, and this far
  /// down, inside the card's empty padding.
  static const double inset = 20;
  static const double drop = 10;

  /// The resting point of the ring on a card at [rect].
  static Offset anchorOf(Rect rect) => Offset(rect.left + inset, rect.top + drop);

  @override
  ConsumerState<PlanchetteOverlay> createState() => _PlanchetteOverlayState();
}

class _PlanchetteOverlayState extends ConsumerState<PlanchetteOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  late PlanchetteTimeline _timeline = const PlanchetteTimeline(0);

  List<String> get _targets => widget.targets.take(3).toList();

  @override
  void initState() {
    super.initState();
    _restart(animate: !ref.read(motionPolicyProvider).isReduced);
  }

  @override
  void didUpdateWidget(PlanchetteOverlay old) {
    super.didUpdateWidget(old);
    final animate = !ref.read(motionPolicyProvider).isReduced;
    // A new search glides again. The semantic results merging into the same search only
    // re-aim the ring: restarting would make it jump around a second after it settled.
    if (old.generation != widget.generation || old.targets.isEmpty) {
      _restart(animate: animate);
    } else if (_targets.length != _timeline.stops) {
      _timeline = PlanchetteTimeline(_targets.length);
      _controller.duration = _timeline.total == Duration.zero
          ? PlanchetteTimeline.fadeIn
          : _timeline.total;
    }
  }

  void _restart({required bool animate}) {
    _timeline = PlanchetteTimeline(_targets.length);
    _controller
      ..stop()
      ..duration = _timeline.total == Duration.zero ? PlanchetteTimeline.fadeIn : _timeline.total;
    if (_targets.isEmpty) return;
    if (animate) {
      _controller.forward(from: 0);
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    final registry = ref.watch(resultRectRegistryProvider);
    if (_targets.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: PlanchettePainter(
            context: context,
            registry: registry,
            targets: _targets,
            timeline: _timeline,
            controller: _controller,
            reduced: reduced,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Paints the Planchette. Public so tests can read where it would draw.
class PlanchettePainter extends CustomPainter {
  PlanchettePainter({
    required this.context,
    required this.registry,
    required this.targets,
    required this.timeline,
    required this.controller,
    required this.reduced,
  }) : super(repaint: Listenable.merge([registry, controller]));

  final BuildContext context;
  final ResultRectRegistry registry;
  final List<String> targets;
  final PlanchetteTimeline timeline;
  final AnimationController controller;
  final bool reduced;

  Offset? _anchor(int index, RenderObject? overlay) {
    final rect = registry.rectOf(targets[index], overlay);
    return rect == null ? null : PlanchetteOverlay.anchorOf(rect);
  }

  /// Where the ring is for [frame], from the targets that are on screen, or null.
  Offset? positionFor(PlanchetteFrame frame, RenderObject? overlay) {
    final a = _anchor(frame.from, overlay);
    final b = _anchor(frame.to, overlay);
    if (a == null && b == null) return null;
    if (a == null) return b;
    if (b == null) return a;
    return Offset.lerp(a, b, frame.progress);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = context.findRenderObject();
    final frame = reduced
        ? PlanchetteFrame(from: 0, to: 0, progress: 1, locked: true, opacity: 1)
        : timeline.frameAt(timeline.total * controller.value);
    final at = positionFor(frame, overlay);
    if (at == null) return;

    final alpha = frame.opacity;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = PlanchetteOverlay.strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = VesperColors.textSecondary.withValues(alpha: alpha);
    canvas
      ..drawCircle(at, PlanchetteOverlay.ringRadius, ring)
      // The pointer tip: a short stroke along the card's top edge.
      ..drawLine(
        at.translate(PlanchetteOverlay.ringRadius + 1, 0),
        at.translate(PlanchetteOverlay.ringRadius + 1 + PlanchetteOverlay.tipLength, 0),
        ring,
      );
    if (frame.locked) {
      canvas.drawCircle(at, 2.5, Paint()..color = VesperColors.accent.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(PlanchettePainter old) =>
      old.targets.join('|') != targets.join('|') ||
      old.reduced != reduced ||
      old.timeline.stops != timeline.stops;
}
