import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../app/motion.dart';
import '../theme/vesper_colors.dart';
import '../theme/vesper_metrics.dart';
import 'ambient_clock.dart';
import 'lantern.dart';
import 'shader_cache.dart';

/// Loads and shares the app's fragment shaders. Overridden in `main` with a cache that
/// has already been preloaded.
final shaderCacheProvider = Provider<ShaderCache>((ref) {
  final cache = ShaderCache();
  ref.onDispose(cache.dispose);
  return cache;
});

/// The Mists of Forgetfulness behind one card (REQ-SPK-01).
///
/// Paints, behind [child] and never over it: a slow haze that gathers in the margins,
/// a veil under the text that stays at or below 4%, and two or three frost filaments in
/// the top-left and bottom-right corners. Everything scales with
/// `Decay.mistIntensity(prominence)`, so a crisp, pinned or lit card paints nothing.
///
/// Performance: the haze comes from ONE [ui.FragmentShader] shared by every card (see
/// [ShaderCache]). Each card sets the uniforms right before its own draw call, and sits
/// in its own [RepaintBoundary], so the 200th card costs a rect draw, not a shader.
class MistVeil extends ConsumerWidget {
  const MistVeil({
    required this.prominence,
    required this.child,
    this.seed = '',
    this.radius = VesperMetrics.radiusCard,
    super.key,
  });

  /// Current prominence in [0.45, 1] (already animated toward 1 while the card is lit).
  final double prominence;
  final String seed;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    final cache = ref.watch(shaderCacheProvider);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: _MistLayer(
                prominence: prominence,
                seed: seed,
                radius: radius,
                reduced: reduced,
                shader: cache.shader(VesperShaders.mist),
                clock: AmbientClockScope.maybeOf(context),
                lantern: LanternScope.maybeOf(context),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _MistLayer extends LeafRenderObjectWidget {
  const _MistLayer({
    required this.prominence,
    required this.seed,
    required this.radius,
    required this.reduced,
    required this.shader,
    required this.clock,
    required this.lantern,
  });

  final double prominence;
  final String seed;
  final double radius;
  final bool reduced;
  final ui.FragmentShader? shader;
  final AmbientClock? clock;
  final LanternController? lantern;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderMistLayer(
    prominence: prominence,
    seed: seed,
    radius: radius,
    reduced: reduced,
    shader: shader,
    clock: clock,
    lantern: lantern,
  );

  @override
  void updateRenderObject(BuildContext context, RenderMistLayer renderObject) {
    renderObject
      ..prominence = prominence
      ..seed = seed
      ..radius = radius
      ..reduced = reduced
      ..shader = shader
      ..clock = clock
      ..lantern = lantern;
  }
}

/// Paints one card's mist. Public so tests can drive it directly.
class RenderMistLayer extends RenderBox {
  RenderMistLayer({
    required this._prominence,
    required this._seed,
    required this._radius,
    required this._reduced,
    required this._shader,
    required this._clock,
    required this._lantern,
  });

  /// Width of the margin band that holds no text (the card padding), in dp.
  static const double marginWidth = 22;

  /// Veil in the margins and corners. The veil under the text is
  /// [Decay.maxVeilAlpha] (4%).
  static const double marginAlpha = 0.18;

  /// Frost filaments stay under 16% alpha (design-system.md).
  static const double frostAlpha = 0.15;

  double _prominence;
  String _seed;
  double _radius;
  bool _reduced;
  ui.FragmentShader? _shader;
  AmbientClock? _clock;
  LanternController? _lantern;
  bool _listeningClock = false;
  bool _listeningLantern = false;

  double get prominence => _prominence;
  set prominence(double value) {
    if (value == _prominence) return;
    _prominence = value;
    _updateListening();
    markNeedsPaint();
  }

  set seed(String value) {
    if (value == _seed) return;
    _seed = value;
    markNeedsPaint();
  }

  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  set reduced(bool value) {
    if (value == _reduced) return;
    _reduced = value;
    _updateListening();
    markNeedsPaint();
  }

  set shader(ui.FragmentShader? value) {
    if (identical(value, _shader)) return;
    _shader = value;
    _updateListening();
    markNeedsPaint();
  }

  set clock(AmbientClock? value) {
    if (identical(value, _clock)) return;
    _stopClock();
    _clock = value;
    _updateListening();
  }

  set lantern(LanternController? value) {
    if (identical(value, _lantern)) return;
    _stopLantern();
    _lantern = value;
    _updateListening();
  }

  double get _intensity => Decay.mistIntensity(_prominence);

  // The haze drifts only when there is something to drift and motion is allowed.
  bool get _animates => !_reduced && _shader != null && _intensity > 0;

  void _updateListening() {
    if (!attached) return;
    final clock = _clock;
    if (clock != null) {
      if (_animates && !_listeningClock) {
        clock.addListener(markNeedsPaint);
        _listeningClock = true;
      } else if (!_animates && _listeningClock) {
        _stopClock();
      }
    }
    final lantern = _lantern;
    if (lantern != null) {
      final wantsLantern = !_reduced;
      if (wantsLantern && !_listeningLantern) {
        lantern.addListener(markNeedsPaint);
        _listeningLantern = true;
      } else if (!wantsLantern && _listeningLantern) {
        _stopLantern();
      }
    }
  }

  void _stopClock() {
    if (_listeningClock) _clock?.removeListener(markNeedsPaint);
    _listeningClock = false;
  }

  void _stopLantern() {
    if (_listeningLantern) _lantern?.removeListener(markNeedsPaint);
    _listeningLantern = false;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _updateListening();
  }

  @override
  void detach() {
    _stopClock();
    _stopLantern();
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool hitTestSelf(Offset position) => false;

  @override
  void paint(PaintingContext context, Offset offset) {
    final intensity = _intensity;
    final lanternCenter = _lanternCenter(offset);
    if (intensity <= 0 && lanternCenter == null) return;

    final canvas = context.canvas;
    final rect = offset & size;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(_radius - 1)));

    if (intensity > 0) {
      final shader = _shader;
      if (shader != null) {
        _paintShaderHaze(canvas, rect, shader, intensity, lanternCenter);
      } else {
        _paintFallbackHaze(canvas, rect, intensity);
      }
    }
    if (lanternCenter != null) paintLanternGlow(canvas, lanternCenter);
    if (intensity > 0) _paintFrost(canvas, rect, intensity);
    canvas.restore();
  }

  /// The lantern in canvas coordinates when it is close enough to touch this card.
  Offset? _lanternCenter(Offset offset) {
    final global = _reduced ? null : _lantern?.pointer;
    if (global == null || !attached || !hasSize) return null;
    final local = globalToLocal(global);
    final reach = Offset.zero & size;
    if (!reach.inflate(VesperMetrics.lanternRadius).contains(local)) return null;
    return offset + local;
  }

  void _paintShaderHaze(
    Canvas canvas,
    Rect rect,
    ui.FragmentShader shader,
    double intensity,
    Offset? lanternCenter,
  ) {
    final mist = VesperColors.mist;
    final lantern = lanternCenter == null ? null : lanternCenter - rect.topLeft;
    // The shared shader: uniforms are set for THIS card immediately before its draw.
    shader
      ..setFloat(0, rect.width)
      ..setFloat(1, rect.height)
      ..setFloat(2, _reduced ? 0 : (_clock?.seconds ?? 0))
      ..setFloat(3, intensity)
      ..setFloat(4, mist.r)
      ..setFloat(5, mist.g)
      ..setFloat(6, mist.b)
      ..setFloat(7, Decay.maxVeilAlpha)
      ..setFloat(8, marginAlpha)
      ..setFloat(9, marginWidth)
      ..setFloat(10, lantern?.dx ?? 0)
      ..setFloat(11, lantern?.dy ?? 0)
      ..setFloat(12, lantern == null ? 0 : VesperMetrics.lanternRadius);
    canvas
      ..save()
      ..translate(rect.left, rect.top)
      ..drawRect(Offset.zero & rect.size, Paint()..shader = shader)
      ..restore();
  }

  /// No shader: a flat veil under the text plus four soft margin strips.
  void _paintFallbackHaze(Canvas canvas, Rect rect, double intensity) {
    final mist = VesperColors.mist;
    canvas.drawRect(rect, Paint()..color = mist.withValues(alpha: Decay.veilAlpha(_prominence)));
    final strong = mist.withValues(alpha: marginAlpha * intensity);
    final none = mist.withValues(alpha: 0);
    const band = marginWidth;
    void strip(Rect area, Alignment from, Alignment to) {
      canvas.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: from,
            end: to,
            colors: [strong, none],
          ).createShader(area),
      );
    }

    strip(
      Rect.fromLTWH(rect.left, rect.top, rect.width, band),
      Alignment.topCenter,
      Alignment.bottomCenter,
    );
    strip(
      Rect.fromLTWH(rect.left, rect.bottom - band, rect.width, band),
      Alignment.bottomCenter,
      Alignment.topCenter,
    );
    strip(
      Rect.fromLTWH(rect.left, rect.top, band, rect.height),
      Alignment.centerLeft,
      Alignment.centerRight,
    );
    strip(
      Rect.fromLTWH(rect.right - band, rect.top, band, rect.height),
      Alignment.centerRight,
      Alignment.centerLeft,
    );
  }

  /// Two or three 1 dp filaments in the top-left and bottom-right corners, inside the
  /// padding where no text sits.
  void _paintFrost(Canvas canvas, Rect rect, double intensity) {
    final paint = Paint()
      ..color = VesperColors.mist.withValues(alpha: frostAlpha * intensity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final jitter = _jitter(_seed);
    final count = intensity > 0.55 ? 3 : 2;

    Path corner(double sx, double sy) {
      final path = Path();
      for (var i = 0; i < count; i++) {
        final d = 9.0 + i * 5.5 + jitter[i];
        path
          ..moveTo(0, d * sy)
          ..quadraticBezierTo(d * 0.28 * sx, d * 0.28 * sy, d * sx, 0);
      }
      // One short radial filament, the "cobweb" thread.
      path
        ..moveTo(2 * sx, 2 * sy)
        ..lineTo((15 + jitter[3]) * sx, (15 + jitter[3]) * sy);
      return path;
    }

    canvas
      ..save()
      ..translate(rect.left, rect.top)
      ..drawPath(corner(1, 1), paint)
      ..restore()
      ..save()
      ..translate(rect.right, rect.bottom)
      ..drawPath(corner(-1, -1), paint)
      ..restore();
  }

  static List<double> _jitter(String seed) {
    var hash = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    final random = math.Random(hash);
    return List.generate(4, (_) => random.nextDouble() * 3 - 1.5);
  }
}
