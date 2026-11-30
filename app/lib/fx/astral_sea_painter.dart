import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../features/astral/astral_camera.dart';
import '../features/astral/astral_scene.dart';
import '../theme/vesper_colors.dart';
import '../theme/vesper_icons.dart';
import 'ambient_clock.dart';
import 'wax_seal.dart';

/// What the painter keeps between frames: the recorded pictures of the layers that do not move
/// and the text it has already laid out. Owned by the screen's state, so a rebuild of the painter
/// never throws the work away (spec 04, task 9.2: `Picture` caching for static layers).
class AstralPaintCache {
  ui.Picture? _starfield;
  Size? _starfieldSize;

  /// One soft disc, 128 px wide, that every constellation hull is drawn from. A gradient is costly
  /// to fill over a big area every frame; one small image scaled to each hull is not.
  ui.Image? _hull;

  ui.Picture? _statics;
  AstralScene? _staticsScene;
  int _staticsBucket = 0;
  Object? _staticsDim;

  final Map<String, TextPainter> _text = {};

  /// When the bottle was first drawn, in clock seconds: it drifts ashore from then.
  double? bottleSince;

  /// How many times the static layer has been recorded. Tests read it.
  int staticRecordings = 0;

  TextPainter text(String text, TextStyle style, {TextAlign align = TextAlign.left}) {
    final key = '${style.hashCode}|${style.color}|$text';
    var painter = _text[key];
    if (painter == null) {
      if (_text.length > 240) {
        for (final p in _text.values) {
          p.dispose();
        }
        _text.clear();
      }
      painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textAlign: align,
        maxLines: 1,
        ellipsis: '...',
      )..layout(maxWidth: 180);
      _text[key] = painter;
    }
    return painter;
  }

  void dispose() {
    _starfield?.dispose();
    _hull?.dispose();
    _hull = null;
    _statics?.dispose();
    for (final p in _text.values) {
      p.dispose();
    }
    _text.clear();
    _starfield = null;
    _statics = null;
  }
}

/// The small card that drifts ashore at the bottom of the map: today's Serendipity pairing.
class AstralBottle {
  const AstralBottle();

  /// The card's size on screen.
  static const size = Size(60, 42);

  /// The resting place of the bottle in a view of [view]: low on the right, above the shore edge.
  /// [bottomInset] lifts it clear of a bar over the bottom of the view (the phone's tab bar).
  static Rect restingRect(Size view, {double bottomInset = 0}) => Rect.fromLTWH(
    view.width - size.width - 72,
    view.height - size.height - 36 - bottomInset,
    size.width,
    size.height,
  );
}

/// The Astral Sea (spec 04, task 9.2, Requirement 11): the whole vault as a star chart in one
/// paint pass per frame.
///
/// From back to front: a starfield of fine noise; softly pulsing constellation hulls; then one
/// cached [ui.Picture] with the faint skeleton lines, the threads (a contradiction as a doubled
/// line), the stars (size by recency, brightness by prominence) and the lines to the dossier
/// seals; then highlight and selection rings; then, at constant screen size, the terracotta
/// wax-seal nodes, the labels that appear at zoom thresholds and the Serendipity bottle.
///
/// The cached picture is re-recorded only when the scene, the search highlight or the zoom
/// bucket changes, never when the camera pans. While motion is reduced the hulls hold still and
/// the bottle rests on the shore.
class AstralSeaPainter extends CustomPainter {
  AstralSeaPainter({
    required this.scene,
    required this.camera,
    required this.cache,
    required this.labelStyle,
    required this.captionStyle,
    required this.sealStyle,
    this.clock,
    this.highlight,
    this.selected,
    this.bottle,
    this.bottomInset = 0,
    this.reducedMotion = false,
  }) : super(repaint: Listenable.merge([camera, ?clock]));

  final AstralScene scene;
  final AstralCamera camera;
  final AstralPaintCache cache;

  /// Constellation names.
  final TextStyle labelStyle;

  /// Memory titles shown when zoomed in, and dossier names.
  final TextStyle captionStyle;

  /// The initial stamped in a seal.
  final TextStyle sealStyle;

  /// Null while motion is reduced or the app is hidden: everything stands still.
  final AmbientClock? clock;

  /// Star indexes that match the search. While set, the other stars dim.
  final Set<int>? highlight;
  final int? selected;
  final AstralBottle? bottle;

  /// The height of a bar over the bottom of the view, which the bottle rests above.
  final double bottomInset;
  final bool reducedMotion;

  /// Zoom at which constellation names fade out, and memory titles fade in.
  static const double namesUntil = 1.6;
  static const double titlesFrom = 2.0;
  static const double sealRadius = 13;

  static const _pulsePeriod = 7.0;
  static const _driftSeconds = 6.0;

  bool get _moving => !reducedMotion && clock != null && clock!.active;
  double get _seconds => _moving ? clock!.seconds : 0;

  @override
  void paint(Canvas canvas, Size size) {
    camera.attachViewport(size);
    final scale = camera.scale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    canvas.drawPicture(_starfield(size));

    // ---- the map layers, in map units
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-camera.centerX, -camera.centerY);
    final view = camera.visible.inflate(80);
    _hulls(canvas, view);
    canvas.drawPicture(_staticLayer(scale));
    _rings(canvas, scale);
    canvas.restore();

    // ---- constant screen size
    _seals(canvas, size);
    _labels(canvas, size, scale);
    if (bottle != null) _bottle(canvas, size);
    canvas.restore();
  }

  // ---------------------------------------------------------------- starfield

  ui.Picture _starfield(Size size) {
    final cached = cache._starfield;
    if (cached != null && cache._starfieldSize == size) return cached;
    cached?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    // Fine noise, fixed for a given size: a hundred and fifty faint points and a few brighter ones.
    final random = math.Random(size.width.round() * 31 + size.height.round());
    final dot = Paint()..style = PaintingStyle.fill;
    final count = math.max(60, (size.width * size.height / 7000).round());
    for (var i = 0; i < count; i++) {
      final bright = random.nextDouble() < 0.06;
      dot.color = VesperColors.textSecondary.withValues(
        alpha: bright ? 0.38 : 0.06 + random.nextDouble() * 0.14,
      );
      canvas.drawCircle(
        Offset(random.nextDouble() * size.width, random.nextDouble() * size.height),
        bright ? 1.1 : 0.6,
        dot,
      );
    }
    final picture = recorder.endRecording();
    cache
      .._starfield = picture
      .._starfieldSize = size;
    return picture;
  }

  // ---------------------------------------------------------------- hulls

  ui.Image _hullImage() {
    final cached = cache._hull;
    if (cached != null) return cached;
    const side = 128.0;
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawCircle(
      const Offset(side / 2, side / 2),
      side / 2,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(side / 2, side / 2),
          side / 2,
          [
            VesperColors.mist,
            VesperColors.mist.withValues(alpha: 0.4),
            VesperColors.mist.withValues(alpha: 0),
          ],
          const [0.0, 0.6, 1.0],
        ),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side.toInt(), side.toInt());
    picture.dispose();
    return cache._hull = image;
  }

  void _hulls(Canvas canvas, Rect view) {
    final t = _seconds;
    final image = _hullImage();
    final source = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    for (final c in scene.clusters) {
      final disc = Rect.fromCircle(center: Offset(c.cx, c.cy), radius: c.radius * 1.15);
      if (!view.overlaps(disc)) continue;
      final pulse = _moving
          ? 0.04 * math.sin(2 * math.pi * (t / _pulsePeriod + c.index * 0.137))
          : 0.0;
      canvas.drawImageRect(
        image,
        source,
        disc,
        Paint()
          ..filterQuality = FilterQuality.low
          ..color = VesperColors.mist.withValues(alpha: 0.11 + pulse),
      );
    }
  }

  // ---------------------------------------------------------------- the cached layer

  ui.Picture _staticLayer(double scale) {
    // Strokes are recorded at a width that reads as one pixel at this zoom, so the layer is
    // recorded again when the zoom has moved by about a quarter of an octave.
    final bucket = (math.log(scale) / math.ln2 * 2).round();
    final dimKey = highlight;
    final cached = cache._statics;
    if (cached != null &&
        identical(cache._staticsScene, scene) &&
        cache._staticsBucket == bucket &&
        identical(cache._staticsDim, dimKey)) {
      return cached;
    }
    cached?.dispose();
    cache.staticRecordings++;
    final picture = _record(math.pow(2, bucket / 2).toDouble());
    cache
      .._statics = picture
      .._staticsScene = scene
      .._staticsBucket = bucket
      .._staticsDim = dimKey;
    return picture;
  }

  ui.Picture _record(double scale) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final px = 1 / scale; // one screen pixel in map units
    final dimmed = highlight != null;

    Paint line(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;

    // The skeleton: a hairline from each star to its nearest neighbor.
    final skeleton = Path();
    for (var i = 0; i < scene.skeletonA.length; i++) {
      final a = scene.skeletonA[i];
      final b = scene.skeletonB[i];
      skeleton
        ..moveTo(scene.xs[a], scene.ys[a])
        ..lineTo(scene.xs[b], scene.ys[b]);
    }
    canvas.drawPath(skeleton, line(VesperColors.mist.withValues(alpha: 0.16), px));

    // Threads: faint stone lines; a contradiction is a doubled line.
    final stone = Path();
    final doubled = Path();
    for (var i = 0; i < scene.threadA.length; i++) {
      final a = scene.threadA[i];
      final b = scene.threadB[i];
      final ax = scene.xs[a];
      final ay = scene.ys[a];
      final bx = scene.xs[b];
      final by = scene.ys[b];
      if (scene.threadContradiction[i]) {
        final dx = bx - ax;
        final dy = by - ay;
        final len = math.sqrt(dx * dx + dy * dy);
        if (len == 0) continue;
        final nx = -dy / len * 1.6 * px;
        final ny = dx / len * 1.6 * px;
        doubled
          ..moveTo(ax + nx, ay + ny)
          ..lineTo(bx + nx, by + ny)
          ..moveTo(ax - nx, ay - ny)
          ..lineTo(bx - nx, by - ny);
      } else {
        stone
          ..moveTo(ax, ay)
          ..lineTo(bx, by);
      }
    }
    canvas.drawPath(stone, line(VesperColors.mist.withValues(alpha: 0.42), px));
    canvas.drawPath(doubled, line(VesperColors.accent.withValues(alpha: 0.55), px));

    // Lines from each dossier seal to the memories it was read from.
    final tethers = Path();
    for (final seal in scene.seals) {
      for (final s in seal.stars) {
        tethers
          ..moveTo(seal.x, seal.y)
          ..lineTo(scene.xs[s], scene.ys[s]);
      }
    }
    canvas.drawPath(tethers, line(VesperColors.accent.withValues(alpha: 0.28), px));

    // Stars.
    final star = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < scene.length; i++) {
      final lit = highlight?.contains(i) ?? false;
      var alpha = 0.34 + 0.66 * scene.brightness[i];
      if (dimmed) {
        // A search hit shines at full strength, however long it has rested (Requirement 7.3).
        alpha = lit ? 1.0 : alpha * 0.35;
      }
      final big = scene.radii[i] >= 4.4;
      star.color = (big ? VesperColors.textPrimary : VesperColors.textSecondary).withValues(
        alpha: alpha,
      );
      // Never smaller than about a pixel and a half on screen, however far out the view is.
      canvas.drawCircle(Offset(scene.xs[i], scene.ys[i]), math.max(scene.radii[i], 1.6 * px), star);
    }
    return recorder.endRecording();
  }

  // ---------------------------------------------------------------- rings

  void _rings(Canvas canvas, double scale) {
    final px = 1 / scale;
    final lit = highlight;
    if (lit != null && lit.isNotEmpty) {
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * px
        ..color = VesperColors.accent.withValues(alpha: 0.85);
      for (final i in lit) {
        if (i < 0 || i >= scene.length) continue;
        canvas.drawCircle(Offset(scene.xs[i], scene.ys[i]), scene.radii[i] + 4 * px, ring);
      }
    }
    final s = selected;
    if (s != null && s >= 0 && s < scene.length) {
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * px
        ..color = VesperColors.textPrimary;
      canvas.drawCircle(Offset(scene.xs[s], scene.ys[s]), scene.radii[s] + 6 * px, ring);
    }
  }

  // ---------------------------------------------------------------- seals and labels

  /// The screen position of seal [index].
  Offset sealCenter(int index) => camera.toScreen(scene.seals[index].x, scene.seals[index].y);

  void _seals(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    for (var i = 0; i < scene.seals.length; i++) {
      final seal = scene.seals[i];
      final center = sealCenter(i);
      if (!bounds.inflate(sealRadius).contains(center)) continue;
      canvas.drawPath(
        WaxSealPainter.edge(center, sealRadius, seal.id),
        Paint()
          ..style = PaintingStyle.fill
          ..color = VesperColors.accentFill,
      );
      canvas.drawCircle(
        center,
        sealRadius * 0.68,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = VesperColors.onAccentFill.withValues(alpha: 0.35),
      );
      final initial = cache.text(seal.initial, sealStyle);
      initial.paint(canvas, center - Offset(initial.width / 2, initial.height / 2));
    }
  }

  void _labels(Canvas canvas, Size size, double scale) {
    // Constellation names when looking at the whole sea.
    final names = ((namesUntil + 0.4 - scale) / 0.5).clamp(0.0, 1.0);
    if (names > 0) {
      for (final c in scene.clusters) {
        if (c.label.isEmpty) continue;
        final anchor = camera.toScreen(c.cx, c.cy - c.radius * 1.12);
        if (!(Offset.zero & size).inflate(60).contains(anchor)) continue;
        final style = labelStyle.copyWith(
          color: VesperColors.textSecondary.withValues(alpha: 0.85 * names),
        );
        final p = cache.text(c.label.join(', '), style);
        p.paint(canvas, anchor - Offset(p.width / 2, p.height + 2));
      }
    }
    // Dossier names from a middling zoom.
    if (scale >= 0.7) {
      for (var i = 0; i < scene.seals.length; i++) {
        final c = sealCenter(i);
        if (!(Offset.zero & size).inflate(60).contains(c)) continue;
        final p = cache.text(scene.seals[i].name, captionStyle);
        p.paint(canvas, c + Offset(-p.width / 2, sealRadius + 3));
      }
    }
    // Memory titles when close.
    final titles = ((scale - titlesFrom + 0.4) / 0.5).clamp(0.0, 1.0);
    if (titles > 0) {
      final style = captionStyle.copyWith(
        color: VesperColors.textSecondary.withValues(alpha: titles),
      );
      // Titles that would sit on top of one another are left out: the star's turn comes round
      // again when the view is closer. Stars with a search hit, or the open one, go first.
      final taken = <Rect>[];
      final bounds = (Offset.zero & size).inflate(-4);
      final order = <int>[...?highlight, ?selected, for (var i = 0; i < scene.length; i++) i];
      final done = <int>{};
      for (final i in order) {
        if (taken.length >= 48) break;
        if (i < 0 || i >= scene.length || !done.add(i)) continue;
        // While a search is on, only the matches are named: the rest stay quiet stars.
        if (highlight != null && !highlight!.contains(i) && i != selected) continue;
        final at = camera.toScreen(scene.xs[i], scene.ys[i]);
        if (!bounds.contains(at)) continue;
        final p = cache.text(scene.titles[i], style);
        final origin = at + Offset(-p.width / 2, scene.radii[i] * scale + 4);
        final box = (origin & p.size).inflate(3);
        if (taken.any(box.overlaps)) continue;
        taken.add(box);
        p.paint(canvas, origin);
      }
    }
  }

  // ---------------------------------------------------------------- the bottle

  /// Where the bottle is at [seconds] after it first appeared (at rest under reduced motion).
  static Rect bottleRectAt(
    Size view, {
    required double progress,
    required double bob,
    double bottomInset = 0,
  }) {
    final rest = AstralBottle.restingRect(view, bottomInset: bottomInset);
    final eased = 1 - math.pow(1 - progress.clamp(0.0, 1.0), 3).toDouble();
    final startX = -AstralBottle.size.width - 24;
    return Rect.fromLTWH(
      startX + (rest.left - startX) * eased,
      rest.top + bob,
      rest.width,
      rest.height,
    );
  }

  void _bottle(Canvas canvas, Size size) {
    final t = _seconds;
    final since = cache.bottleSince ??= t;
    final progress = _moving ? ((t - since) / _driftSeconds) : 1.0;
    final bob = _moving ? 3 * math.sin(2 * math.pi * t / 4.5) : 0.0;
    final rect = bottleRectAt(size, progress: progress, bob: bob, bottomInset: bottomInset);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.fill
        ..color = VesperColors.surface,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = VesperColors.hairline,
    );
    // The feather mark, from the icon font.
    final icon = VesperIcons.brand;
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: 20,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: VesperColors.textSecondary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    glyph.paint(canvas, rect.center - Offset(glyph.width / 2, glyph.height / 2));
    glyph.dispose();
    // A small terracotta dot: something new has washed up.
    canvas.drawCircle(
      rect.topRight + const Offset(-8, 8),
      2.5,
      Paint()
        ..style = PaintingStyle.fill
        ..color = VesperColors.accent,
    );
  }

  /// Whether a tap at [position] lands on the bottle.
  static bool hitsBottle(Size view, Offset position, {double bottomInset = 0}) =>
      AstralBottle.restingRect(view, bottomInset: bottomInset).inflate(10).contains(position) ||
      bottleRectAt(
        view,
        progress: 1,
        bob: 3,
        bottomInset: bottomInset,
      ).inflate(10).contains(position);

  @override
  bool shouldRepaint(AstralSeaPainter old) =>
      old.scene != scene ||
      old.highlight != highlight ||
      old.selected != selected ||
      old.bottle != bottle ||
      old.bottomInset != bottomInset ||
      old.reducedMotion != reducedMotion ||
      old.clock != clock ||
      old.camera != camera ||
      old.labelStyle != labelStyle ||
      old.captionStyle != captionStyle ||
      old.sealStyle != sealStyle;
}
