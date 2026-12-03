import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../features/astral/astral_camera.dart';
import '../features/astral/astral_scene.dart';
import '../theme/vesper_colors.dart';
import 'ambient_clock.dart';
import 'wax_seal.dart';

/// What the painter keeps between frames: the recorded pictures of the layers that do not move
/// and the text it has already laid out. Owned by the screen's state, so a rebuild of the painter
/// never throws the work away (spec 04, task 9.2: `Picture` caching for static layers).
class AstralPaintCache {
  ui.Picture? _starfield;
  Size? _starfieldSize;

  /// One soft disc, 128 px wide, that every constellation's nebula is drawn from. A gradient is
  /// costly to fill over a big area every frame; one small image scaled to each disc is not.
  ui.Image? _hull;

  ui.Picture? _statics;
  AstralScene? _staticsScene;
  int _staticsBucket = 0;
  Object? _staticsDim;

  /// The stars and seals lit by the focus, kept so the same focus gives the same set object (the
  /// static layer is only recorded again when this changes).
  AstralScene? _litScene;
  AstralFocus? _litFocus;
  Set<int>? _litStars;
  Set<int>? _litSeals;

  final Map<String, TextPainter> _text = {};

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

  void _lightFor(AstralScene scene, AstralFocus? focus) {
    if (identical(_litScene, scene) && _litFocus == focus) return;
    _litScene = scene;
    _litFocus = focus;
    _litStars = focus == null ? null : scene.litStars(focus);
    _litSeals = focus == null ? null : scene.litSeals(focus);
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

/// The Astral Sea (spec 04, task 9.2, Requirement 11): the whole vault as a star chart in one
/// paint pass per frame.
///
/// From back to front: a starfield of fine noise; a soft nebula behind each constellation; one
/// cached [ui.Picture] with the stars (size by recency, brightness by prominence, a larger glowing
/// star for pinned and primary memories); then, only while a memory or a person is picked or
/// hovered, the arcs to its direct connections in warm terracotta and amber, with everything
/// unrelated dimmed to 30%; then highlight and selection rings; then, at constant screen size,
/// the wax-seal people, the topic badge above each constellation, short captions and, when close,
/// memory titles.
///
/// The cached picture is re-recorded only when the scene, the dimmed set or the zoom bucket
/// changes, never when the camera pans. While motion is reduced the nebulae hold still.
class AstralSeaPainter extends CustomPainter {
  AstralSeaPainter({
    required this.scene,
    required this.camera,
    required this.cache,
    required this.labelStyle,
    required this.countStyle,
    required this.captionStyle,
    required this.sealStyle,
    this.clock,
    this.highlight,
    this.selected,
    this.focus,
    this.activeCluster,
    this.reducedMotion = false,
  }) : super(repaint: Listenable.merge([camera, ?clock]));

  final AstralScene scene;
  final AstralCamera camera;
  final AstralPaintCache cache;

  /// The topic on a constellation's badge.
  final TextStyle labelStyle;

  /// The count on a constellation's badge.
  final TextStyle countStyle;

  /// Memory titles and captions, and dossier names.
  final TextStyle captionStyle;

  /// The initial stamped in a seal.
  final TextStyle sealStyle;

  /// Null while motion is reduced or the app is hidden: everything stands still.
  final AmbientClock? clock;

  /// Star indexes that match the search. While set, the other stars dim.
  final Set<int>? highlight;
  final int? selected;

  /// The memory or person picked or hovered. Its direct connections are drawn as arcs and
  /// everything unrelated dims.
  final AstralFocus? focus;

  /// The constellation chosen with a filter pill, or null for all.
  final int? activeCluster;
  final bool reducedMotion;

  /// How bright an unrelated star, seal or caption stays while something is picked.
  static const double dimAlpha = 0.30;

  /// Zoom from which memory titles fade in.
  static const double titlesFrom = 2.0;
  static const double sealRadius = 13;

  static const _pulsePeriod = 7.0;

  bool get _moving => !reducedMotion && clock != null && clock!.active;
  double get _seconds => _moving ? clock!.seconds : 0;

  /// What stays at full strength: the search matches if there is a search, else what the focus
  /// reaches. Null when nothing is dimmed.
  Set<int>? get _litStars {
    final search = highlight;
    if (search != null) return search;
    cache._lightFor(scene, focus);
    return cache._litStars;
  }

  Set<int>? get _litSeals {
    if (highlight != null && focus == null) return null;
    cache._lightFor(scene, focus);
    return cache._litSeals;
  }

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
    final view = camera.visible.inflate(120);
    _nebulae(canvas, view);
    canvas.drawPicture(_staticLayer(scale));
    _arcs(canvas, scale);
    _rings(canvas, scale);
    canvas.restore();

    // ---- constant screen size
    _seals(canvas, size);
    _labels(canvas, size, scale);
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

  // ---------------------------------------------------------------- nebulae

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
            VesperColors.textPrimary,
            VesperColors.textPrimary.withValues(alpha: 0.4),
            VesperColors.textPrimary.withValues(alpha: 0),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side.toInt(), side.toInt());
    picture.dispose();
    return cache._hull = image;
  }

  /// A soft warm glow behind each constellation, so a group reads as one thing.
  void _nebulae(Canvas canvas, Rect view) {
    final t = _seconds;
    final image = _hullImage();
    final source = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    for (final c in scene.clusters) {
      final disc = Rect.fromCircle(center: Offset(c.cx, c.cy), radius: c.radius * 1.4);
      if (!view.overlaps(disc)) continue;
      final pulse = _moving
          ? 0.02 * math.sin(2 * math.pi * (t / _pulsePeriod + c.index * 0.137))
          : 0.0;
      final active = activeCluster == c.index;
      final alpha = (active ? 0.26 : 0.16) + pulse;
      canvas.drawImageRect(
        image,
        source,
        disc,
        Paint()
          ..filterQuality = FilterQuality.low
          ..colorFilter = ColorFilter.mode(
            VesperColors.accent.withValues(alpha: alpha),
            BlendMode.srcIn,
          ),
      );
    }
  }

  // ---------------------------------------------------------------- the cached layer

  ui.Picture _staticLayer(double scale) {
    // Marks are recorded at a size that reads right at this zoom, so the layer is recorded again
    // when the zoom has moved by about a quarter of an octave.
    final bucket = (math.log(scale) / math.ln2 * 2).round();
    final dimKey = _litStars;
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
    final lit = _litStars;

    final star = Paint()..style = PaintingStyle.fill;
    final spark = Path();
    for (var i = 0; i < scene.length; i++) {
      final isLit = lit?.contains(i) ?? false;
      var alpha = 0.34 + 0.66 * scene.brightness[i];
      if (lit != null) {
        // A search hit or a connection shines at full strength, however long it has rested
        // (Requirement 7.3); everything else drops to 30%.
        alpha = isLit ? 1.0 : alpha * dimAlpha;
      }
      final center = Offset(scene.xs[i], scene.ys[i]);
      if (scene.primary[i]) {
        // A larger glowing star: a soft halo, then a four-point star.
        final outer = math.max(scene.radii[i] * 1.9, 3.5 * px);
        final halo = outer * 2.6;
        star.shader = ui.Gradient.radial(center, halo, [
          VesperColors.accent.withValues(alpha: 0.42 * alpha),
          VesperColors.accent.withValues(alpha: 0),
        ]);
        canvas.drawCircle(center, halo, star);
        star.shader = null;
        _sparkle(spark, center, outer, outer * 0.42);
        star.color = VesperColors.textPrimary.withValues(alpha: alpha);
        canvas.drawPath(spark, star);
        spark.reset();
        continue;
      }
      final big = scene.radii[i] >= 4.4;
      star.color = (big ? VesperColors.textPrimary : VesperColors.textSecondary).withValues(
        alpha: alpha,
      );
      // Never smaller than about a pixel and a half on screen, however far out the view is.
      canvas.drawCircle(center, math.max(scene.radii[i], 1.6 * px), star);
    }
    return recorder.endRecording();
  }

  /// A four-point star around [c]: points [outer] away, waist [inner].
  static void _sparkle(Path path, Offset c, double outer, double inner) {
    for (var k = 0; k < 8; k++) {
      final radius = k.isEven ? outer : inner;
      final angle = -math.pi / 2 + k * math.pi / 4;
      final p = Offset(c.dx + radius * math.cos(angle), c.dy + radius * math.sin(angle));
      if (k == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
  }

  // ---------------------------------------------------------------- arcs and rings

  Path _arc(Offset a, Offset b, int side) {
    final mid = Offset.lerp(a, b, 0.5)!;
    final d = b - a;
    final len = d.distance;
    // A gentle bow to one side: 18% of the length, always the same side for the same pair.
    final normal = len == 0 ? Offset.zero : Offset(-d.dy / len, d.dx / len);
    final control = mid + normal * (len * 0.18 * side);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(control.dx, control.dy, b.dx, b.dy);
  }

  /// The arcs from the picked star or seal to what it is directly connected to. Nothing is drawn
  /// while nothing is picked.
  void _arcs(Canvas canvas, double scale) {
    final f = focus;
    if (f == null) return;
    final px = 1 / scale;
    final thread = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8 * px
      ..color = VesperColors.connection.withValues(alpha: 0.95);
    final person = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6 * px
      ..color = VesperColors.connectionGlow.withValues(alpha: 0.9);
    final i = f.star;
    if (i != null && i >= 0 && i < scene.length) {
      final from = Offset(scene.xs[i], scene.ys[i]);
      for (final j in scene.neighbors[i]) {
        final to = Offset(scene.xs[j], scene.ys[j]);
        canvas.drawPath(_arc(from, to, i < j ? 1 : -1), thread);
      }
      for (final s in scene.sealsOfStar[i]) {
        final seal = scene.seals[s];
        canvas.drawPath(_arc(from, Offset(seal.x, seal.y), 1), person);
      }
      return;
    }
    final s = f.seal;
    if (s != null && s >= 0 && s < scene.seals.length) {
      final seal = scene.seals[s];
      final from = Offset(seal.x, seal.y);
      for (final j in seal.stars) {
        canvas.drawPath(_arc(from, Offset(scene.xs[j], scene.ys[j]), 1), person);
      }
    }
  }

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
    // The memories the picked one reaches, ringed in amber.
    final f = focus;
    if (f != null) {
      cache._lightFor(scene, f);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * px
        ..color = VesperColors.connectionGlow.withValues(alpha: 0.95);
      for (final i in cache._litStars ?? const <int>{}) {
        if (i < 0 || i >= scene.length || i == f.star) continue;
        canvas.drawCircle(Offset(scene.xs[i], scene.ys[i]), scene.radii[i] + 5 * px, ring);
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
    final lit = _litSeals;
    for (var i = 0; i < scene.seals.length; i++) {
      final seal = scene.seals[i];
      final center = sealCenter(i);
      if (!bounds.inflate(sealRadius).contains(center)) continue;
      final dim = lit != null && !lit.contains(i);
      if (dim) {
        canvas.saveLayer(
          Rect.fromCircle(center: center, radius: sealRadius + 2),
          Paint()..color = VesperColors.canvas.withValues(alpha: dimAlpha),
        );
      }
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
      if (dim) canvas.restore();
    }
  }

  void _labels(Canvas canvas, Size size, double scale) {
    final visible = (Offset.zero & size).inflate(60);
    final taken = <Rect>[];
    final lit = _litStars;
    double starAlpha(int i) => lit == null || lit.contains(i) ? 1.0 : dimAlpha;

    // The topic badge above each constellation: its name and how many memories it holds.
    for (final c in scene.clusters) {
      final anchor = camera.toScreen(c.cx, c.cy - c.radius);
      if (!visible.contains(anchor)) continue;
      final active = activeCluster == c.index;
      final name = cache.text(
        scene.clusterName(c.index),
        labelStyle.copyWith(
          color: active
              ? VesperColors.textPrimary
              : VesperColors.textPrimary.withValues(alpha: 0.92),
        ),
      );
      final count = cache.text('${c.count}', countStyle);
      const padX = 12.0;
      const padY = 6.0;
      const gap = 10.0;
      final height = math.max(name.height, count.height) + padY * 2;
      final width = padX + name.width + gap + 1 + gap + count.width + padX;
      // Nudge a badge up when it would sit on another one, so a zoomed-out map stays readable.
      var rect = Rect.fromLTWH(anchor.dx - width / 2, anchor.dy - height - 8, width, height);
      for (var tries = 0; tries < 3 && taken.any(rect.overlaps); tries++) {
        rect = rect.shift(Offset(0, -(height + 4)));
      }
      final pill = RRect.fromRectAndRadius(rect, Radius.circular(height / 2));
      // Frosted glass: a translucent surface, a lighter upper half and a hairline edge.
      canvas.drawRRect(
        pill,
        Paint()
          ..style = PaintingStyle.fill
          ..color = VesperColors.surface.withValues(alpha: 0.78),
      );
      canvas.save();
      canvas.clipRRect(pill);
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height / 2),
        Paint()..color = VesperColors.textPrimary.withValues(alpha: 0.045),
      );
      canvas.restore();
      canvas.drawRRect(
        pill,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = active ? VesperColors.accent.withValues(alpha: 0.7) : VesperColors.hairline,
      );
      name.paint(canvas, Offset(rect.left + padX, rect.top + (height - name.height) / 2));
      final dividerX = rect.left + padX + name.width + gap;
      canvas.drawLine(
        Offset(dividerX, rect.top + padY + 2),
        Offset(dividerX, rect.bottom - padY - 2),
        Paint()
          ..strokeWidth = 1
          ..color = VesperColors.hairline,
      );
      count.paint(canvas, Offset(dividerX + 1 + gap, rect.top + (height - count.height) / 2));
      taken.add(rect.inflate(2));
    }

    bool place(Rect box) {
      if (taken.any(box.overlaps)) return false;
      taken.add(box);
      return true;
    }

    // Dossier names.
    for (var i = 0; i < scene.seals.length; i++) {
      final c = sealCenter(i);
      if (!visible.contains(c)) continue;
      final dim = _litSeals != null && !_litSeals!.contains(i);
      final style = dim
          ? captionStyle.copyWith(color: VesperColors.textSecondary.withValues(alpha: dimAlpha))
          : captionStyle;
      final p = cache.text(scene.seals[i].name, style);
      final origin = c + Offset(-p.width / 2, sealRadius + 3);
      if (place((origin & p.size).inflate(3))) p.paint(canvas, origin);
    }

    // A short caption under each primary star: pinned memories and the heart of each group.
    final bounds = (Offset.zero & size).inflate(-4);
    for (var i = 0; i < scene.length; i++) {
      if (!scene.primary[i]) continue;
      final at = camera.toScreen(scene.xs[i], scene.ys[i]);
      if (!bounds.contains(at)) continue;
      final style = captionStyle.copyWith(
        color: VesperColors.textStrong.withValues(alpha: starAlpha(i)),
      );
      final p = cache.text(AstralScene.shortCaption(scene.titles[i]), style);
      final origin = at + Offset(-p.width / 2, scene.radii[i] * 1.9 * scale + 6);
      if (place((origin & p.size).inflate(3))) p.paint(canvas, origin);
    }

    // Memory titles when close.
    final titles = ((scale - titlesFrom + 0.4) / 0.5).clamp(0.0, 1.0);
    if (titles > 0) {
      final style = captionStyle.copyWith(
        color: VesperColors.textSecondary.withValues(alpha: titles),
      );
      // Titles that would sit on top of one another are left out: the star's turn comes round
      // again when the view is closer. Stars with a search hit, or the open one, go first.
      final order = <int>[...?highlight, ?selected, for (var i = 0; i < scene.length; i++) i];
      final done = <int>{};
      var shown = 0;
      for (final i in order) {
        if (shown >= 48) break;
        if (i < 0 || i >= scene.length || !done.add(i)) continue;
        if (scene.primary[i]) continue;
        // While a search is on, only the matches are named: the rest stay quiet stars.
        if (highlight != null && !highlight!.contains(i) && i != selected) continue;
        final at = camera.toScreen(scene.xs[i], scene.ys[i]);
        if (!bounds.contains(at)) continue;
        final p = cache.text(scene.titles[i], style);
        final origin = at + Offset(-p.width / 2, scene.radii[i] * scale + 4);
        if (!place((origin & p.size).inflate(3))) continue;
        p.paint(canvas, origin);
        shown++;
      }
    }
  }

  @override
  bool shouldRepaint(AstralSeaPainter old) =>
      old.scene != scene ||
      old.highlight != highlight ||
      old.selected != selected ||
      old.focus != focus ||
      old.activeCluster != activeCluster ||
      old.reducedMotion != reducedMotion ||
      old.clock != clock ||
      old.camera != camera ||
      old.labelStyle != labelStyle ||
      old.countStyle != countStyle ||
      old.captionStyle != captionStyle ||
      old.sealStyle != sealStyle;
}
