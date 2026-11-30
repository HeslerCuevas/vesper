import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/vesper_colors.dart';
import '../theme/vesper_metrics.dart';
import 'ash_particles.dart';

/// One card turning to ash: where it was on screen and what it looked like.
class AshEvent {
  AshEvent({required this.cardId, required this.rect, this.image, this.pixels, this.seed = 1});

  final String cardId;

  /// The card's rectangle in global (screen) coordinates.
  final Rect rect;

  /// The snapshot, or null when it could not be taken. The painter then fades a flat card.
  final ui.Image? image;

  /// The snapshot as straight RGBA, to color the particles; null when it could not be read.
  final Uint8List? pixels;
  final int seed;

  /// Completed by the overlay when the animation ends.
  final Completer<void> done = Completer<void>();

  void dispose() => image?.dispose();
}

/// The colors a fleck falls back to when the snapshot could not be read: warm stone, a
/// lighter stone and a little terracotta, all taken from the palette.
List<int> ashPalette() => [
  VesperColors.mist.toARGB32(),
  VesperColors.textSecondary.toARGB32(),
  VesperColors.mist.toARGB32(),
  VesperColors.elevated.toARGB32(),
  VesperColors.accent.toARGB32(),
];

/// Draws one dissolve frame (spec 03 task 6.4): the card snapshot eroding on `ash.frag`
/// (or, with no shader or no snapshot, a plain fading image or card), then the particles.
/// With [reduced] there are no particles: the card only fades and settles.
class AshDissolvePainter extends CustomPainter {
  AshDissolvePainter({
    required this.progress,
    required this.pool,
    required this.reduced,
    this.image,
    this.shader,
    super.repaint,
  });

  /// 0 (whole card) to 1 (gone).
  final double progress;
  final AshParticlePool pool;
  final bool reduced;
  final ui.Image? image;
  final ui.FragmentShader? shader;

  /// Whether the shader path will be used for this frame.
  bool get usesShader => !reduced && shader != null && image != null;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    if (reduced) {
      _paintFade(canvas, rect, 1 - p, settle: 0.04 * p);
      return;
    }
    if (usesShader) {
      _paintEroding(canvas, rect, p);
    } else {
      _paintFade(canvas, rect, 1 - p, settle: 0);
    }
    _paintParticles(canvas);
  }

  void _paintEroding(Canvas canvas, Rect rect, double p) {
    final s = shader!;
    final ash = VesperColors.mist;
    s
      ..setFloat(0, rect.width)
      ..setFloat(1, rect.height)
      ..setFloat(2, p)
      ..setFloat(3, ash.r)
      ..setFloat(4, ash.g)
      ..setFloat(5, ash.b)
      ..setImageSampler(0, image!);
    canvas.drawRect(rect, Paint()..shader = s);
  }

  /// A plain fade of the snapshot (or of a flat card when there is none), and in the
  /// reduced case a slight collapse toward the bottom edge.
  void _paintFade(Canvas canvas, Rect rect, double opacity, {required double settle}) {
    if (opacity <= 0) return;
    canvas.save();
    if (settle > 0) {
      canvas
        ..translate(0, rect.height * settle)
        ..scale(1, 1 - settle);
    }
    final img = image;
    if (img != null) {
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        rect,
        Paint()..color = VesperColors.canvas.withValues(alpha: opacity),
      );
    } else {
      final shape = RRect.fromRectAndRadius(rect, const Radius.circular(VesperMetrics.radiusCard));
      canvas
        ..drawRRect(shape, Paint()..color = VesperColors.surface.withValues(alpha: opacity))
        ..drawRRect(
          shape.deflate(0.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = VesperColors.hairline.withValues(alpha: VesperColors.hairline.a * opacity),
        );
    }
    canvas.restore();
  }

  void _paintParticles(Canvas canvas) {
    final paint = Paint();
    for (var i = 0; i < pool.count; i++) {
      final a = pool.alphaOf(i);
      if (a <= 0.01) continue;
      final o = i * AshParticlePool.stride;
      final x = pool.data[o + AshParticlePool.xOffset];
      final y = pool.data[o + AshParticlePool.yOffset];
      final r = pool.data[o + AshParticlePool.sizeOffset] / 2;
      paint.color = Color(pool.colors[i]).withValues(alpha: a * 0.9);
      // Flat flecks: tiny rounded squares, no blur.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 2),
          Radius.circular(r * 0.4),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(AshDissolvePainter old) =>
      old.progress != progress ||
      old.reduced != reduced ||
      old.image != image ||
      old.shader != shader;
}

/// Plays one [AshEvent] over the card's place on screen: 1,200 ms with 220 particles, or a
/// 200 ms fade under reduced motion. Calls [onDone] once, when it has finished.
class AshDissolveOverlay extends StatefulWidget {
  const AshDissolveOverlay({
    required this.event,
    required this.reduced,
    required this.onDone,
    this.shader,
    super.key,
  });

  final AshEvent event;
  final bool reduced;
  final ui.FragmentShader? shader;
  final VoidCallback onDone;

  /// How long a dissolve lasts.
  static Duration durationFor({required bool reduced}) =>
      reduced ? VesperMetrics.reducedFade : VesperMetrics.ashDissolve;

  @override
  State<AshDissolveOverlay> createState() => _AshDissolveOverlayState();
}

class _AshDissolveOverlayState extends State<AshDissolveOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final AshParticlePool _pool;
  double _lastValue = 0;

  @override
  void initState() {
    super.initState();
    final duration = AshDissolveOverlay.durationFor(reduced: widget.reduced);
    _pool = AshParticlePool();
    if (!widget.reduced) {
      _pool.seed(
        width: widget.event.rect.width,
        height: widget.event.rect.height,
        palette: ashPalette(),
        pixels: widget.event.pixels,
        pixelWidth: widget.event.image?.width ?? 0,
        pixelHeight: widget.event.image?.height ?? 0,
        seed: widget.event.seed,
      );
    }
    _controller = AnimationController(vsync: this, duration: duration)
      ..addListener(() {
        final seconds = (_controller.value - _lastValue) * duration.inMicroseconds / 1e6;
        _lastValue = _controller.value;
        if (!widget.reduced) _pool.advance(seconds);
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rect = widget.event.rect;
    return Positioned.fromRect(
      rect: rect,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: rect.size,
              painter: AshDissolvePainter(
                progress: _controller.value,
                pool: _pool,
                reduced: widget.reduced,
                image: widget.event.image,
                shader: widget.shader,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
