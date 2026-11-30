import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/vesper_colors.dart';
import '../theme/vesper_metrics.dart';
import 'ash_front.dart';
import 'ash_particles.dart';

/// One card turning to ash: where it was on screen and what it looked like.
class AshEvent {
  AshEvent({required this.cardId, required this.rect, this.image, this.seed = 1});

  final String cardId;

  /// The card's rectangle in global (screen) coordinates.
  final Rect rect;

  /// The snapshot, or null when it could not be taken. The painter then wipes a flat card.
  final ui.Image? image;
  final int seed;

  /// How much of the card's slot in the stream has closed, 0 to 1. The overlay drives it as
  /// the front climbs, and the card's [DissolveTarget] shrinks its slot to match, so the
  /// cards below rise as the ash clears instead of jumping when the card is deleted.
  final ValueNotifier<double> collapse = ValueNotifier<double>(0);

  /// Completed by the overlay when the animation ends.
  final Completer<void> done = Completer<void>();

  void dispose() => image?.dispose();
}

/// The stone and charcoal tones a sliver of ash may take, all from the palette: charred
/// warm stone (`ash`), a lighter stone (`mist`) and a charcoal between `ash` and the card
/// surface.
List<int> ashPalette() => [
  VesperColors.ash.toARGB32(),
  VesperColors.mist.toARGB32(),
  _charcoal.toARGB32(),
  VesperColors.ash.toARGB32(),
  _charcoal.toARGB32(),
];

Color get _charcoal => Color.lerp(VesperColors.ash, VesperColors.elevated, 0.45)!;

/// The hairline on the receding front: the terracotta accent, pulled 35% toward the ash so
/// it reads as a glowing-hot edge going to stone rather than as a flame.
Color get ashEmberColor => Color.lerp(VesperColors.accent, VesperColors.ash, 0.35)!;

/// Draws one dissolve frame (spec 03 task 6.4).
///
/// With the shader and a snapshot: the card erodes from the bottom edge upward on
/// `ash.frag`. Without either, the same wipe is drawn with plain canvas calls: the
/// snapshot (or a flat card) under a soft mask whose edge follows the same wavy front. In
/// both cases the wave-front ash is drawn on top. With [reduced] there is no ash and no
/// front: the card only fades and settles.
class AshDissolvePainter extends CustomPainter {
  AshDissolvePainter({
    required this.progress,
    required this.pool,
    required this.reduced,
    this.seed = 1,
    this.image,
    this.shader,
    super.repaint,
  });

  /// 0 (whole card) to 1 (gone).
  final double progress;
  final AshParticlePool pool;
  final bool reduced;

  /// The event's seed: it shapes the wave, so the shader, the wipe and the ash agree.
  final int seed;
  final ui.Image? image;
  final ui.FragmentShader? shader;

  final AshFleck _fleck = AshFleck();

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
      _paintWipe(canvas, rect, p);
    }
    _paintParticles(canvas);
  }

  void _paintEroding(Canvas canvas, Rect rect, double p) {
    final ash = VesperColors.ash;
    final ember = ashEmberColor;
    shader!
      ..setFloat(0, rect.width)
      ..setFloat(1, rect.height)
      ..setFloat(2, p)
      ..setFloat(3, AshFront.seedValue(seed))
      ..setFloat(4, ash.r)
      ..setFloat(5, ash.g)
      ..setFloat(6, ash.b)
      ..setFloat(7, ember.r)
      ..setFloat(8, ember.g)
      ..setFloat(9, ember.b)
      ..setImageSampler(0, image!);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  /// The canvas-only fallback: the card (its snapshot, or a flat card) under a mask that
  /// is opaque above the front, fades over a few dp at the front, and is clear below it.
  void _paintWipe(Canvas canvas, Rect rect, double p) {
    canvas.saveLayer(rect, Paint());
    _paintCard(canvas, rect, 1);
    canvas.drawVertices(_wipeMask(rect, p), BlendMode.src, Paint()..blendMode = BlendMode.dstIn);
    canvas.restore();
  }

  static const double _maskStep = 8;
  static const double _feather = 10;

  ui.Vertices _wipeMask(Rect rect, double p) {
    final columns = (rect.width / _maskStep).ceil() + 1;
    final wave = AshFront.seedValue(seed);
    // Four rows per column: the top edge, where the mask turns from opaque to clear, and
    // the bottom edge. Rows 1 and 2 follow the front.
    final positions = Float32List(columns * 4 * 2);
    final colors = Int32List(columns * 4);
    final indices = Uint16List((columns - 1) * 3 * 6);
    var tri = 0;
    for (var c = 0; c < columns; c++) {
      final x = math.min(c * _maskStep, rect.width);
      final front = rect.height - AshFront.heightAt(x, p, rect.height, wave);
      final opaqueTo = (front - 2).clamp(0.0, rect.height);
      final clearFrom = (front + _feather).clamp(opaqueTo, rect.height);
      final ys = [0.0, opaqueTo, clearFrom, rect.height];
      const alphas = [0xFF000000, 0xFF000000, 0x00000000, 0x00000000];
      for (var r = 0; r < 4; r++) {
        final v = c * 4 + r;
        positions[v * 2] = x;
        positions[v * 2 + 1] = ys[r];
        colors[v] = alphas[r];
      }
      if (c == columns - 1) continue;
      for (var r = 0; r < 3; r++) {
        final a = c * 4 + r;
        final b = (c + 1) * 4 + r;
        indices
          ..[tri++] = a
          ..[tri++] = b
          ..[tri++] = a + 1
          ..[tri++] = b
          ..[tri++] = b + 1
          ..[tri++] = a + 1;
      }
    }
    return ui.Vertices.raw(ui.VertexMode.triangles, positions, colors: colors, indices: indices);
  }

  /// The card at [opacity]: its snapshot, or a flat card when there is none.
  void _paintCard(Canvas canvas, Rect rect, double opacity) {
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
  }

  /// Reduced motion: a plain fade of the card, settling a little toward its bottom edge.
  void _paintFade(Canvas canvas, Rect rect, double opacity, {required double settle}) {
    if (opacity <= 0) return;
    canvas.save();
    if (settle > 0) {
      canvas
        ..translate(0, rect.height * settle)
        ..scale(1, 1 - settle);
    }
    _paintCard(canvas, rect, opacity);
    canvas.restore();
  }

  void _paintParticles(Canvas canvas) {
    final paint = Paint();
    for (var i = 0; i < pool.count; i++) {
      if (!pool.sample(i, _fleck)) continue;
      paint.color = Color(_fleck.color);
      if (_fleck.isSpark) {
        canvas.drawCircle(Offset(_fleck.x, _fleck.y), _fleck.length / 2, paint);
      } else {
        canvas
          ..save()
          ..translate(_fleck.x, _fleck.y)
          ..rotate(_fleck.angle)
          ..drawRect(
            Rect.fromCenter(center: Offset.zero, width: _fleck.length, height: _fleck.thickness),
            paint,
          )
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(AshDissolvePainter old) =>
      old.progress != progress ||
      old.reduced != reduced ||
      old.seed != seed ||
      old.image != image ||
      old.shader != shader;
}

/// Plays one [AshEvent] over the card's place on screen: 1,200 ms of paper eroding from the
/// bottom edge up with a light dusting of ash along the front, or a 200 ms fade under
/// reduced motion. Calls [onDone] once, when it has finished.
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
        ember: ashEmberColor.toARGB32(),
        seed: widget.event.seed,
        cornerRadius: VesperMetrics.radiusCard,
      );
    }
    _controller = AnimationController(vsync: this, duration: duration)
      ..addListener(() {
        final seconds = (_controller.value - _lastValue) * duration.inMicroseconds / 1e6;
        _lastValue = _controller.value;
        if (widget.reduced) return;
        _pool.advance(seconds);
        widget.event.collapse.value = AshFront.collapse(_controller.value);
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
                seed: widget.event.seed,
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
