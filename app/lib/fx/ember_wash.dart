import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../app/motion.dart';
import '../theme/vesper_colors.dart';
import '../theme/vesper_metrics.dart';
import 'ambient_clock.dart';

/// Cursed Embers (REQ-SPK-03, spec 03 Requirement 5): a quiet terracotta wash that rises
/// from the bottom edge of a card, *inside* it, and breathes.
///
/// It is restrained on purpose (`design-system.md`): no border, no outer halo, no blur,
/// one hue. Urgency is carried by intensity (alpha 0.04 to 0.10) and rhythm (a 6 s breath
/// that tightens to 2.4 s). It sits behind the text, so it never lowers text contrast
/// beyond what 10% terracotta on the surface costs, and it lives in its own
/// [RepaintBoundary] so a breathing card repaints alone.
///
/// While motion is reduced the wash is drawn once at its steady intensity. Place it in a
/// `Positioned.fill` behind the card's content.
class EmberWash extends ConsumerStatefulWidget {
  const EmberWash({required this.urgency, this.radius = VesperMetrics.radiusCard, super.key});

  final Urgency urgency;
  final double radius;

  @override
  ConsumerState<EmberWash> createState() => _EmberWashState();
}

class _EmberWashState extends ConsumerState<EmberWash> {
  final EmberBreath _breath = EmberBreath();

  @override
  Widget build(BuildContext context) {
    final urgency = widget.urgency;
    if (!urgency.active) return const SizedBox.shrink();
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: EmberWashPainter(
            urgency: urgency,
            radius: widget.radius,
            breath: reduced ? null : _breath,
            clock: reduced ? null : AmbientClockScope.maybeOf(context),
          ),
        ),
      ),
    );
  }
}

/// The phase of a card's breath. It integrates `dt / period`, so when the period tightens
/// as a deadline nears the wash speeds up smoothly instead of jumping to a new phase.
class EmberBreath {
  double _phase = 0;
  double? _lastSeconds;

  /// The breath, `0.5 + 0.5 sin(2 pi phase)`, in [0, 1], after advancing to [seconds].
  double advance(double seconds, Duration period) {
    final last = _lastSeconds;
    _lastSeconds = seconds;
    final dt = last == null ? 0.0 : math.max(0.0, seconds - last);
    _phase = (_phase + dt / (period.inMicroseconds / Duration.microsecondsPerSecond)) % 1.0;
    return 0.5 + 0.5 * math.sin(2 * math.pi * _phase);
  }
}

/// Paints the wash. Public so tests can read the alpha it would draw.
class EmberWashPainter extends CustomPainter {
  EmberWashPainter({required this.urgency, required this.radius, this.breath, this.clock})
    : super(repaint: clock);

  final Urgency urgency;
  final double radius;

  /// Null while motion is reduced: the wash then shows [Urgency.washAlpha] statically.
  final EmberBreath? breath;
  final AmbientClock? clock;

  /// How far up the card the wash reaches.
  static const double reach = 0.8;

  /// The alpha drawn at the bottom edge for a breath value in [0, 1].
  static double alphaFor(Urgency urgency, double? breath) => urgency.washAlpha * (breath ?? 1.0);

  double get currentAlpha {
    final b = breath;
    final c = clock;
    if (b == null || c == null) return alphaFor(urgency, null);
    return alphaFor(urgency, b.advance(c.seconds, urgency.period));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = currentAlpha;
    if (alpha <= 0 || size.isEmpty) return;
    final rect = Offset.zero & size;
    final accent = VesperColors.accent;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius - 1)))
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              accent.withValues(alpha: alpha),
              accent.withValues(alpha: 0),
            ],
            stops: const [0, reach],
          ).createShader(rect),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(EmberWashPainter old) =>
      old.urgency != urgency || old.radius != radius || old.breath != breath || old.clock != clock;
}
