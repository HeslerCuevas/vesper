import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'vesper_colors.dart';

/// The motion language of everyday interactions: fast (160 to 320 ms), grounded and quiet.
///
/// Ease out for things that arrive and settle, ease in and out for things that trade places.
/// Nothing bounces, nothing loops. Every widget here reads [VesperMotion.reducedOf], so with
/// reduced motion on a state change is instant and no controller is left running.
abstract final class VesperMotion {
  /// The tick of a task: the box fills and the stroke draws.
  static const Duration check = Duration(milliseconds: 180);

  /// The warm pulse around a tick.
  static const Duration glow = Duration(milliseconds: 320);

  /// The strikethrough drawing across a title.
  static const Duration strike = Duration(milliseconds: 220);

  /// A finished task stays where it was this long, so the tick and the strike are seen.
  static const Duration completePause = Duration(milliseconds: 220);

  /// A row folding away, or opening in.
  static const Duration collapse = Duration(milliseconds: 240);

  /// A new memory settling into the stream.
  static const Duration enter = Duration(milliseconds: 260);

  /// A card refining itself after Vesper has read it.
  static const Duration digest = Duration(milliseconds: 220);

  /// An icon trading places with another.
  static const Duration iconSwap = Duration(milliseconds: 180);

  /// A card letting go after a press.
  static const Duration press = Duration(milliseconds: 120);

  /// One section or view replacing another.
  static const Duration fade = Duration(milliseconds: 200);

  /// A banner closing.
  static const Duration banner = Duration(milliseconds: 220);

  static const Curve out = Curves.easeOutCubic;
  static const Curve inOut = Curves.easeInOutCubic;

  /// How far a pressed card gives.
  static const double pressScale = 0.985;

  /// How faint a finished title becomes.
  static const double doneOpacity = 0.55;

  /// How far below its place a new card starts.
  static const double enterOffset = 8;

  /// Whether motion should be left out here: the platform asks for it, or the in-app toggle does.
  static bool reducedOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VesperMotionScope>();
    return (scope?.reduced ?? false) || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
  }

  /// [duration], or zero when motion is reduced.
  static Duration of(BuildContext context, Duration duration) =>
      reducedOf(context) ? Duration.zero : duration;
}

/// Tells the widgets below whether the in-app Reduce motion toggle is on. The app puts one above
/// the router; without one, only the platform's own request counts.
class VesperMotionScope extends InheritedWidget {
  const VesperMotionScope({required this.reduced, required super.child, super.key});

  final bool reduced;

  @override
  bool updateShouldNotify(VesperMotionScope oldWidget) => oldWidget.reduced != reduced;
}

/// A card that gives a little under a finger: `0.985` while pressed, back within 120 ms.
/// With reduced motion it does not move.
class PressScale extends StatelessWidget {
  const PressScale({required this.pressed, required this.child, super.key});

  final bool pressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = VesperMotion.reducedOf(context);
    return AnimatedScale(
      scale: pressed && !reduced ? VesperMotion.pressScale : 1,
      duration: reduced ? Duration.zero : VesperMotion.press,
      curve: VesperMotion.out,
      child: child,
    );
  }
}

/// An icon that trades places with another one: a soft scale and a slight turn over 180 ms.
class IconSwap extends StatelessWidget {
  const IconSwap(this.icon, {required this.size, required this.color, super.key});

  final IconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: AnimatedSwitcher(
      duration: VesperMotion.of(context, VesperMotion.iconSwap),
      switchInCurve: VesperMotion.out,
      switchOutCurve: VesperMotion.out,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
          child: RotationTransition(
            turns: Tween<double>(begin: -0.08, end: 0).animate(animation),
            child: child,
          ),
        ),
      ),
      child: Icon(icon, key: ValueKey<IconData>(icon), size: size, color: color),
    ),
  );
}

/// A short label that fades to its replacement, with the smallest scale, over 180 ms.
class LabelSwap extends StatelessWidget {
  const LabelSwap({required this.text, required this.style, this.maxLines, super.key});

  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: VesperMotion.of(context, VesperMotion.iconSwap),
    switchInCurve: VesperMotion.out,
    switchOutCurve: VesperMotion.out,
    layoutBuilder: (current, previous) =>
        Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
        child: child,
      ),
    ),
    child: Text(
      text,
      key: ValueKey<String>(text),
      style: style,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    ),
  );
}

/// What a memory shows once Vesper has read it (a new title, new words) arrives as a quiet
/// crossfade of 220 ms instead of a snap. Give [child] a key that changes with what it says.
class DigestSwitcher extends StatelessWidget {
  const DigestSwitcher({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: VesperMotion.of(context, VesperMotion.digest),
    switchInCurve: VesperMotion.out,
    switchOutCurve: VesperMotion.out,
    layoutBuilder: (current, previous) =>
        Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
    child: child,
  );
}

/// A new thing arriving: a fade and a settle of [offset] dp upward. It plays once, when this
/// widget is first built with [play] on; later changes to [play] are ignored, so a card that
/// scrolls away and back does not arrive again.
class EntranceFade extends StatefulWidget {
  const EntranceFade({
    required this.child,
    this.play = true,
    this.offset = VesperMotion.enterOffset,
    this.duration = VesperMotion.enter,
    this.onPlayed,
    super.key,
  });

  final Widget child;
  final bool play;
  final double offset;
  final Duration duration;

  /// Called when the entrance starts.
  final VoidCallback? onPlayed;

  @override
  State<EntranceFade> createState() => _EntranceFadeState();
}

class _EntranceFadeState extends State<EntranceFade> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _started = false;
  bool _animated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.play || VesperMotion.reducedOf(context)) {
      _controller.value = 1;
      return;
    }
    _animated = true;
    widget.onPlayed?.call();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_animated) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = VesperMotion.out.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * widget.offset), child: child),
        );
      },
    );
  }
}

/// A thin terracotta ring that swells in around [child] while it is pressed and settles back on
/// release, over 180 ms. It adds no layout: the ring sits just outside [child]. With reduced
/// motion it still marks the press, without the swell.
class PressRing extends StatelessWidget {
  const PressRing({required this.active, required this.child, this.radius = 10, super.key});

  final bool active;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final duration = VesperMotion.of(context, VesperMotion.iconSwap);
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -2,
          top: -2,
          right: -2,
          bottom: -2,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedScale(
                scale: active ? 1 : 0.88,
                duration: duration,
                curve: VesperMotion.out,
                child: AnimatedOpacity(
                  opacity: active ? 1 : 0,
                  duration: duration,
                  curve: VesperMotion.out,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      border: Border.all(
                        color: VesperColors.motionTerracotta.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// The round tick of a task, drawn: an outline that fills with warm terracotta, a check that
/// draws itself in 180 ms, and a faint glow that pulses once around it. Unchecking runs it back.
///
/// Hovering an open one previews the check, as the ring always did. The tick is only a picture;
/// whatever holds it names the control.
class TaskCheck extends StatefulWidget {
  const TaskCheck({
    required this.done,
    this.hovered = false,
    this.size = 22,
    this.animateOnMount = false,
    super.key,
  });

  final bool done;

  /// The pointer is over it: an open tick shows its check in outline.
  final bool hovered;

  final double size;

  /// A done tick that has just appeared draws itself in, instead of being there already.
  final bool animateOnMount;

  @override
  State<TaskCheck> createState() => _TaskCheckState();
}

class _TaskCheckState extends State<TaskCheck> with TickerProviderStateMixin {
  late final AnimationController _check;
  late final AnimationController _glow;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _check = AnimationController(vsync: this, value: widget.done && !widget.animateOnMount ? 1 : 0);
    _glow = AnimationController(vsync: this, duration: VesperMotion.glow);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.animateOnMount && widget.done) _goTo(done: true);
  }

  @override
  void didUpdateWidget(TaskCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.done != widget.done) _goTo(done: widget.done);
  }

  void _goTo({required bool done}) {
    final target = done ? 1.0 : 0.0;
    if (VesperMotion.reducedOf(context)) {
      _check.value = target;
      return;
    }
    unawaited(_check.animateTo(target, duration: VesperMotion.check, curve: VesperMotion.out));
    unawaited(_glow.forward(from: 0));
  }

  @override
  void dispose() {
    _check.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: Listenable.merge([_check, _glow]),
      builder: (context, _) => CustomPaint(
        size: Size.square(widget.size),
        painter: _CheckPainter(
          fill: _check.value,
          glow: _glow.value,
          idle: widget.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
          hint: widget.hovered,
        ),
        child: SizedBox.square(dimension: widget.size),
      ),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({
    required this.fill,
    required this.glow,
    required this.idle,
    required this.hint,
  });

  /// 0 for an open tick, 1 for a done one, in between while it moves.
  final double fill;

  /// Progress of the pulse; 0 and 1 draw none.
  final double glow;
  final Color idle;
  final bool hint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 0.75;
    if (glow > 0 && glow < 1) {
      final g = VesperMotion.out.transform(glow);
      canvas.drawCircle(
        center,
        radius + 1 + 6 * g,
        Paint()..color = VesperColors.motionTerracotta.withValues(alpha: 0.28 * (1 - g)),
      );
      // A thin amber edge on the same pulse, a little ahead of it.
      canvas.drawCircle(
        center,
        radius + 3 + 7 * g,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = VesperColors.motionAmber.withValues(alpha: 0.4 * (1 - g)),
      );
    }
    if (fill > 0) {
      canvas.drawCircle(
        center,
        (radius + 0.75) * fill,
        Paint()..color = VesperColors.motionTerracotta.withValues(alpha: fill),
      );
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Color.lerp(idle, VesperColors.motionTerracotta, fill)!,
    );

    // The check draws from its first stroke to its last, after the fill has begun.
    final drawn = fill > 0 ? ((fill - 0.2) / 0.8).clamp(0.0, 1.0) : (hint ? 1.0 : 0.0);
    if (drawn <= 0) return;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.43, h * 0.67)
      ..lineTo(w * 0.73, h * 0.35);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * drawn),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = fill > 0 ? VesperColors.onAccentFill : idle,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.fill != fill || old.glow != glow || old.idle != idle || old.hint != hint;
}

/// A title that a line is drawn through when its task is done, left to right across each line of
/// it over 220 ms, while it eases to 55% opacity. Reopening draws the line back out.
///
/// It is a plain [Text] underneath, so finders, selection and screen readers see the same words.
class StrikeText extends StatefulWidget {
  const StrikeText(
    this.text, {
    required this.style,
    required this.struck,
    this.maxLines,
    this.animateOnMount = false,
    super.key,
  });

  final String text;
  final TextStyle style;
  final bool struck;
  final int? maxLines;

  /// A struck title that has just appeared draws its line, instead of having it already.
  final bool animateOnMount;

  @override
  State<StrikeText> createState() => _StrikeTextState();
}

class _StrikeTextState extends State<StrikeText> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: widget.struck && !widget.animateOnMount ? 1 : 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.animateOnMount && widget.struck) _goTo(struck: true);
  }

  @override
  void didUpdateWidget(StrikeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.struck != widget.struck) _goTo(struck: widget.struck);
  }

  void _goTo({required bool struck}) {
    final target = struck ? 1.0 : 0.0;
    if (VesperMotion.reducedOf(context)) {
      _controller.value = target;
      return;
    }
    unawaited(
      _controller.animateTo(target, duration: VesperMotion.strike, curve: VesperMotion.inOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(widget.style);
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final overflow = widget.maxLines == null ? null : TextOverflow.ellipsis;
    return AnimatedBuilder(
      animation: _controller,
      child: Text(widget.text, style: widget.style, maxLines: widget.maxLines, overflow: overflow),
      builder: (context, child) => Opacity(
        opacity: lerpDouble(1, VesperMotion.doneOpacity, _controller.value)!,
        child: CustomPaint(
          foregroundPainter: _StrikePainter(
            text: widget.text,
            style: effective,
            maxLines: widget.maxLines,
            direction: direction,
            scaler: scaler,
            progress: _controller.value,
            color: VesperColors.textSecondary,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _StrikePainter extends CustomPainter {
  const _StrikePainter({
    required this.text,
    required this.style,
    required this.maxLines,
    required this.direction,
    required this.scaler,
    required this.progress,
    required this.color,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;
  final TextDirection direction;
  final TextScaler scaler;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || size.isEmpty) return;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: maxLines,
      ellipsis: maxLines == null ? null : '\u2026',
    )..layout(maxWidth: size.width);
    final lines = painter.computeLineMetrics();
    painter.dispose();
    final total = lines.fold<double>(0, (sum, line) => sum + line.width);
    var left = total * progress;
    final fontSize = scaler.scale(style.fontSize ?? 14);
    final paint = Paint()
      ..color = color
      ..strokeWidth = math.max(1, fontSize / 14)
      ..strokeCap = StrokeCap.round;
    for (final line in lines) {
      if (left <= 0) break;
      final length = math.min(line.width, left);
      left -= length;
      final y = line.baseline - fontSize * 0.27;
      canvas.drawLine(Offset(line.left, y), Offset(line.left + length, y), paint);
    }
  }

  @override
  bool shouldRepaint(_StrikePainter old) =>
      old.progress != progress ||
      old.text != text ||
      old.style != style ||
      old.maxLines != maxLines ||
      old.direction != direction ||
      old.scaler != scaler ||
      old.color != color;
}

/// A banner that closes by folding its height away while it fades, over 220 ms, instead of
/// leaving a gap that snaps shut. With reduced motion it is simply gone.
class BannerCollapse extends StatefulWidget {
  const BannerCollapse({required this.visible, required this.child, super.key});

  final bool visible;
  final Widget child;

  @override
  State<BannerCollapse> createState() => _BannerCollapseState();
}

class _BannerCollapseState extends State<BannerCollapse> {
  /// Closed for good: its fold has finished, or it never was open.
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _gone = !widget.visible;
  }

  @override
  void didUpdateWidget(BannerCollapse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible) _gone = false;
  }

  void _ended() {
    if (!widget.visible && !_gone && mounted) setState(() => _gone = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && (_gone || VesperMotion.reducedOf(context))) {
      return const SizedBox.shrink();
    }
    final duration = VesperMotion.of(context, VesperMotion.banner);
    return IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: AnimatedOpacity(
          opacity: widget.visible ? 1 : 0,
          duration: duration,
          curve: VesperMotion.inOut,
          onEnd: _ended,
          child: AnimatedSize(
            duration: duration,
            curve: VesperMotion.out,
            alignment: Alignment.topCenter,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: widget.visible ? 1 : 0,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds one row of a [ChoreographedColumn]. [done] is true while the row shows itself as
/// finished: from the moment it is completed until it has folded away, and, for a task that was
/// just reopened, for the first frame before it is drawn open again.
typedef ChoreographedRowBuilder<T> = Widget Function(BuildContext context, T item, bool done);

class _Gone<T> {
  const _Gone(this.item, this.index, {required this.confirm});

  final T item;

  /// Where it was in the list when it left, so it folds away in place.
  final int index;

  /// It was finished: it stays one beat so the tick and the strike can be seen.
  final bool confirm;
}

/// A column of rows whose arrivals and departures are choreographed instead of snapped.
///
/// - A row that is **finished** (its id is in [completedIds]) does not vanish: it stays where it
///   was and draws its tick and strike (the row is built with `done` true), waits
///   [VesperMotion.completePause], then folds its height away while it fades over
///   [VesperMotion.collapse].
/// - With [lingerRemoved], every departing row folds away, with no pause.
/// - A row that **arrives** after the first frame opens in the same way, and waits
///   [enterDelay] first. One in [reopenedIds] is built finished and draws itself open.
///
/// Nothing here uses a timer: the pause is an animation, so a test that settles is done.
/// With reduced motion every change is instant.
class ChoreographedColumn<T> extends StatefulWidget {
  const ChoreographedColumn({
    required this.items,
    required this.idOf,
    required this.itemBuilder,
    this.completedIds = const {},
    this.reopenedIds = const {},
    this.lingerRemoved = false,
    this.enterDelay = Duration.zero,
    this.ready = true,
    this.header,
    super.key,
  });

  final List<T> items;
  final String Function(T item) idOf;
  final ChoreographedRowBuilder<T> itemBuilder;
  final Set<String> completedIds;
  final Set<String> reopenedIds;
  final bool lingerRemoved;
  final Duration enterDelay;

  /// Off while what the rows come from is still loading: whatever is there when it turns on is
  /// the starting point, not an arrival.
  final bool ready;

  /// Shown above the rows, for as long as there are any (a departing one counts).
  final Widget? header;

  @override
  State<ChoreographedColumn<T>> createState() => _ChoreographedColumnState<T>();
}

class _ChoreographedColumnState<T> extends State<ChoreographedColumn<T>> {
  final _gone = <String, _Gone<T>>{};
  Set<String> _present = const {};
  Set<String> _entering = const {};

  @override
  void initState() {
    super.initState();
    _present = _ids(widget.items);
  }

  Set<String> _ids(List<T> items) => {for (final item in items) widget.idOf(item)};

  @override
  void didUpdateWidget(ChoreographedColumn<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ids = _ids(widget.items);
    if (!widget.ready || !oldWidget.ready) {
      _present = ids;
      _entering = const {};
      return;
    }
    final reduced = VesperMotion.reducedOf(context);
    for (var i = 0; i < oldWidget.items.length; i++) {
      final item = oldWidget.items[i];
      final id = widget.idOf(item);
      if (ids.contains(id) || _gone.containsKey(id)) continue;
      final completed = widget.completedIds.contains(id);
      if (reduced || !(completed || widget.lingerRemoved)) continue;
      _gone[id] = _Gone<T>(item, i, confirm: completed);
    }
    // A row that came back (Undo) stands up where it is.
    _gone.removeWhere((id, _) => ids.contains(id));
    _entering = ids.difference(_present);
    _present = ids;
  }

  @override
  Widget build(BuildContext context) {
    final rows = <({T item, _Gone<T>? gone})>[
      for (final item in widget.items) (item: item, gone: null),
    ];
    final leaving = _gone.values.toList()..sort((a, b) => a.index.compareTo(b.index));
    for (final g in leaving) {
      rows.insert(math.min(g.index, rows.length), (item: g.item, gone: g));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?widget.header,
        for (final row in rows)
          _RowSlot(
            key: ValueKey<String>(widget.idOf(row.item)),
            collapsing: row.gone != null,
            confirm: row.gone?.confirm ?? false,
            entering: _entering.contains(widget.idOf(row.item)),
            fromDone: widget.reopenedIds.contains(widget.idOf(row.item)),
            enterDelay: widget.enterDelay,
            builder: (done) => widget.itemBuilder(context, row.item, done),
            onGone: () {
              if (mounted) setState(() => _gone.remove(widget.idOf(row.item)));
            },
          ),
      ],
    );
  }
}

class _RowSlot extends StatefulWidget {
  const _RowSlot({
    required this.collapsing,
    required this.confirm,
    required this.entering,
    required this.fromDone,
    required this.enterDelay,
    required this.builder,
    required this.onGone,
    super.key,
  });

  final bool collapsing;
  final bool confirm;
  final bool entering;
  final bool fromDone;
  final Duration enterDelay;
  final Widget Function(bool done) builder;
  final VoidCallback onGone;

  @override
  State<_RowSlot> createState() => _RowSlotState();
}

class _RowSlotState extends State<_RowSlot> with SingleTickerProviderStateMixin {
  late final AnimationController _wait = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _then?.call();
    });
  VoidCallback? _then;

  late bool _open = !widget.entering;
  late bool _done = widget.entering && widget.fromDone;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.entering) return;
    if (VesperMotion.reducedOf(context)) {
      _open = true;
      _done = false;
      return;
    }
    void open() {
      if (mounted) {
        setState(() {
          _open = true;
          _done = false;
        });
      }
    }

    if (widget.enterDelay > Duration.zero) {
      _after(widget.enterDelay, open);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => open());
    }
  }

  void _after(Duration delay, VoidCallback then) {
    _then = then;
    _wait
      ..duration = delay
      ..forward(from: 0);
  }

  @override
  void didUpdateWidget(_RowSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.collapsing && !oldWidget.collapsing) {
      if (widget.confirm) {
        // The tick and the strike play in place, then the row folds away.
        _done = true;
        _after(VesperMotion.completePause, () {
          if (mounted) setState(() => _open = false);
        });
      } else {
        _open = false;
      }
    } else if (!widget.collapsing && oldWidget.collapsing) {
      _wait.stop();
      _done = false;
      _open = true;
    }
  }

  @override
  void dispose() {
    _wait.dispose();
    super.dispose();
  }

  void _ended() {
    if (widget.collapsing && !_open) widget.onGone();
  }

  @override
  Widget build(BuildContext context) {
    final duration = VesperMotion.of(context, VesperMotion.collapse);
    return IgnorePointer(
      ignoring: widget.collapsing,
      child: ExcludeSemantics(
        excluding: widget.collapsing,
        child: AnimatedOpacity(
          opacity: _open ? 1 : 0,
          duration: duration,
          curve: VesperMotion.out,
          onEnd: _ended,
          child: AnimatedSize(
            duration: duration,
            curve: VesperMotion.out,
            alignment: Alignment.topCenter,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: _open ? 1 : 0,
              child: widget.builder(_done),
            ),
          ),
        ),
      ),
    );
  }
}
