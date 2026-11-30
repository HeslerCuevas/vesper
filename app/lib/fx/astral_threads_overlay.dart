import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/vesper_colors.dart';
import 'ambient_clock.dart';
import 'result_rect_registry.dart';

/// A thread between two result cards.
@immutable
class AstralThread {
  const AstralThread(this.a, this.b, {this.cited = false});

  final String a;
  final String b;

  /// Connects two cards an answer cites together: drawn in terracotta. Other threads are
  /// stone.
  final bool cited;

  @override
  bool operator ==(Object other) =>
      other is AstralThread && other.a == a && other.b == b && other.cited == cited;

  @override
  int get hashCode => Object.hash(a, b, cited);
}

/// The path of a thread from [from] to [to] (cubic Bezier), for two card rectangles.
///
/// Cards in one column connect through a gentle arc in the gutter beside them, so the line is
/// seen in the space between cards and not only behind them. Cards in different columns connect
/// through an S curve across the gap.
Path astralThreadPath(Rect from, Rect to, {bool arcToRight = true}) {
  final a = from.center;
  final b = to.center;
  final path = Path()..moveTo(a.dx, a.dy);
  final sameColumn = (a.dx - b.dx).abs() < math.min(from.width, to.width) * 0.5;
  if (sameColumn) {
    final edge = arcToRight ? math.max(from.right, to.right) : math.min(from.left, to.left);
    final bulge = edge + (arcToRight ? 40 : -40);
    final dy = b.dy - a.dy;
    path.cubicTo(bulge, a.dy + dy * 0.12, bulge, b.dy - dy * 0.12, b.dx, b.dy);
  } else {
    final midX = (a.dx + b.dx) / 2;
    path.cubicTo(midX, a.dy, midX, b.dy, b.dx, b.dy);
  }
  return path;
}

/// [path] as a dashed line: [dash] dp drawn, [gap] dp skipped, starting [phase] dp in.
Path dashPath(Path path, {double dash = 6, double gap = 6, double phase = 0}) {
  final out = Path();
  final period = dash + gap;
  for (final metric in path.computeMetrics()) {
    var d = -(phase % period);
    while (d < metric.length) {
      final start = math.max(0.0, d);
      final end = math.min(metric.length, d + dash);
      if (end > start) out.addPath(metric.extractPath(start, end), Offset.zero);
      d += period;
    }
  }
  return out;
}

/// The Astral Threads (spec 04, task 4.2): fine hairline Bezier threads between result cards
/// that share a Memory Thread or are co-cited by the answer.
///
/// A 1 dp `mist` stroke at 40% (terracotta only for cited-answer threads), with a slowly moving
/// dash and no glow. It is placed under the cards, so a thread passes behind them and text is
/// never covered. While motion is reduced the dashes stand still.
class AstralThreadsOverlay extends ConsumerWidget {
  const AstralThreadsOverlay({required this.threads, super.key});

  final List<AstralThread> threads;

  /// The slow drift of the dashes, in dp per second.
  static const double dashSpeed = 6;
  static const double strokeWidth = 1;
  static const double stoneAlpha = 0.4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (threads.isEmpty) return const SizedBox.shrink();
    final registry = ref.watch(resultRectRegistryProvider);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: AstralThreadsPainter(
            context: context,
            registry: registry,
            threads: threads,
            // Null while motion is reduced (the clock is paused): static dashes.
            clock: AmbientClockScope.maybeOf(context),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class AstralThreadsPainter extends CustomPainter {
  AstralThreadsPainter({
    required this.context,
    required this.registry,
    required this.threads,
    this.clock,
  }) : super(repaint: Listenable.merge([registry, ?clock]));

  final BuildContext context;
  final ResultRectRegistry registry;
  final List<AstralThread> threads;
  final AmbientClock? clock;

  /// The threads whose two cards are both on screen, with their rectangles.
  List<(AstralThread, Rect, Rect)> visible(RenderObject? overlay) => [
    for (final t in threads)
      if (registry.rectOf(t.a, overlay) case final a?)
        if (registry.rectOf(t.b, overlay) case final b?) (t, a, b),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = context.findRenderObject();
    final phase = clock == null || !clock!.active
        ? 0.0
        : clock!.seconds * AstralThreadsOverlay.dashSpeed;
    final stone = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AstralThreadsOverlay.strokeWidth
      ..color = VesperColors.mist.withValues(alpha: AstralThreadsOverlay.stoneAlpha);
    final cited = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AstralThreadsOverlay.strokeWidth
      ..color = VesperColors.accent.withValues(alpha: 0.7);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final (index, (thread, a, b)) in visible(overlay).indexed) {
      final path = astralThreadPath(a, b, arcToRight: index.isEven);
      canvas.drawPath(dashPath(path, phase: phase), thread.cited ? cited : stone);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(AstralThreadsPainter old) =>
      old.threads != threads || old.clock != clock || old.registry != registry;
}
