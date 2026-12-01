import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show TargetPlatform, ValueListenable, ValueNotifier, defaultTargetPlatform, visibleForTesting;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart' show Sfx;

import '../app/motion.dart';
import '../app/providers.dart';
import '../data/expiry/expiry_sweeper.dart';
import '../services/sound/sound_engine.dart';
import '../services/vesper_log.dart';
import 'ash_dissolve.dart';
import 'mist_veil.dart';
import 'shader_cache.dart';

/// Where cards turn to ash (spec 03 task 6.4).
///
/// Cards that can be dissolved register themselves with a [DissolveTarget]. When the
/// `ExpirySweeper` asks for a visible card, the controller:
///
/// 1. takes a snapshot of the card with `RenderRepaintBoundary.toImage` (at most 1.5x);
/// 2. hides the card and hands an [AshEvent] to the [AshStage], which plays it for 1,200 ms
///    (a 200 ms fade under reduced motion);
/// 3. completes, and keeps the card hidden until the sweeper has deleted it.
///
/// Every step is guarded. A snapshot that fails or hangs (the engine never answers under a
/// widget test's fake clock) becomes a flat fading card; a shader that did not compile
/// becomes the same wipe drawn with canvas calls. The animation never blocks the deletion: the
/// sweeper stops waiting after 1.5 s, and the controller stops waiting for the overlay a
/// little after the animation's own length.
class AshStageController extends ChangeNotifier implements DissolveStage {
  AshStageController({
    required this.shaders,
    required this.isReduced,
    this.onDissolveStart,
    this.snapshotTimeout = const Duration(milliseconds: 150),
    @visibleForTesting this.snapshotOverride,
  });

  final ShaderCache shaders;

  /// Read when a dissolve starts, so a change of the setting applies to the next one.
  final bool Function() isReduced;

  /// Called once as each dissolve begins: the crackle sound and the heavy haptic.
  final void Function(String cardId)? onDissolveStart;

  /// The longest the snapshot may take before the dissolve goes on without it.
  final Duration snapshotTimeout;

  /// Replaces the engine snapshot in tests that need it to fail or to hang.
  final Future<ui.Image?> Function(RenderBox box)? snapshotOverride;

  final Map<String, GlobalKey> _targets = {};
  final Set<String> _hidden = {};
  final Map<String, Future<void>> _playing = {};
  final Map<String, ValueNotifier<double>> _collapses = {};
  static final ValueNotifier<double> _whole = ValueNotifier<double>(0);
  final List<AshEvent> _events = [];

  /// The dissolves playing now, for the [AshStage].
  List<AshEvent> get events => List.unmodifiable(_events);

  bool isHidden(String cardId) => _hidden.contains(cardId);

  /// How much of the slot of [cardId] has closed, 0 (whole) to 1 (gone). Only a card that is\n  /// dissolving, or has dissolved and is waiting to be deleted, has any.
  ValueListenable<double> collapseOf(String cardId) => _collapses[cardId] ?? _whole;

  /// The shared `ash.frag`, or null while it loads or after it failed to compile.
  ui.FragmentShader? get shader => shaders.shader(VesperShaders.ash);

  void register(String cardId, GlobalKey key) => _targets[cardId] = key;

  void unregister(String cardId, GlobalKey key) {
    if (identical(_targets[cardId], key)) _targets.remove(cardId);
  }

  @override
  bool isOnScreen(String cardId) {
    final key = _targets[cardId];
    final context = key?.currentContext;
    if (context == null || !context.mounted) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) return false;
    final view = View.maybeOf(context);
    if (view == null) return false;
    final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
    return screen.overlaps(box.localToGlobal(Offset.zero) & box.size);
  }

  @override
  Future<void> dissolve(String cardId) => _playing[cardId] ??= _play(cardId).whenComplete(() {
    // A block body: returning the removed future would make it wait for itself.
    _playing.remove(cardId);
  });

  Future<void> _play(String cardId) async {
    AshEvent? event;
    try {
      final key = _targets[cardId];
      final context = key?.currentContext;
      if (key == null || context == null || !context.mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached) return;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      final reduced = isReduced();

      // Start loading the shader for next time; this dissolve uses it only if it is ready.
      unawaited(shaders.preload(VesperShaders.ash));

      final image = await _snapshot(box, View.maybeOf(context)?.devicePixelRatio ?? 1);

      event = AshEvent(cardId: cardId, rect: rect, image: image, seed: cardId.hashCode);
      _collapses[cardId] = event.collapse;
      // Hide the card only now that its picture has been taken.
      _hidden.add(cardId);
      _events.add(event);
      notifyListeners();
      onDissolveStart?.call(cardId);

      // The stage completes `done` when the animation ends. If no stage is mounted (or it
      // stalls) this stops waiting shortly after the animation's own length.
      final length = AshDissolveOverlay.durationFor(reduced: reduced);
      await event.done.future.timeout(length + const Duration(milliseconds: 300), onTimeout: () {});
    } on Object catch (error, stack) {
      vesperLog('Ash dissolve of $cardId failed: $error\n$stack');
    } finally {
      if (event != null) {
        _events.remove(event);
        event.dispose();
        notifyListeners();
      }
    }
  }

  /// The card as an image, or null when the engine cannot or will not give one in time.
  Future<ui.Image?> _snapshot(RenderBox box, double devicePixelRatio) async {
    final override = snapshotOverride;
    if (override != null) {
      try {
        return await override(box).timeout(snapshotTimeout);
      } on Object {
        return null;
      }
    }
    if (box is! RenderRepaintBoundary) return null;
    try {
      final future = box.toImage(pixelRatio: math.min(devicePixelRatio, 1.5));
      return await future.timeout(
        snapshotTimeout,
        onTimeout: () {
          // It may still arrive later: release it instead of leaking it.
          future.then((late) => late.dispose()).ignore();
          return Future<ui.Image>.error(TimeoutException('snapshot', snapshotTimeout));
        },
      );
    } on Object catch (error) {
      vesperLog('Card snapshot unavailable, dissolving without it: $error');
      return null;
    }
  }

  /// The overlay finished playing [event].
  void finished(AshEvent event) {
    if (!event.done.isCompleted) event.done.complete();
  }

  @override
  void release(String cardId) {
    final hidden = _hidden.remove(cardId);
    final collapsed = _collapses.remove(cardId) != null;
    if (hidden || collapsed) notifyListeners();
  }

  @override
  void dispose() {
    for (final event in _events) {
      event.dispose();
    }
    _events.clear();
    super.dispose();
  }
}

/// The provider of the one [AshStageController].
final ashStageProvider = Provider<AshStageController>((ref) {
  final controller = AshStageController(
    shaders: ref.watch(shaderCacheProvider),
    isReduced: () => ref.read(motionPolicyProvider).isReduced,
    onDissolveStart: (id) => ref.read(dissolveStartHookProvider)(),
  );
  ref.onDispose(controller.dispose);
  return controller;
});

/// The ember crackle that plays as a card dissolves, when audio is on (spec 03 task 6.5,
/// Requirement 4.6), synthesized by the sound engine (spec 06).
final crackleSoundProvider = Provider<void Function()>(
  (ref) =>
      () => ref.read(soundEngineProvider).play(Sfx.crackle),
);

/// The heavy haptic tap of a dissolve. Only phones and tablets have one.
final dissolveHapticProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      await HapticFeedback.heavyImpact();
    }
  },
);

/// Called as each Ash Dissolve begins: the crackle (when audio is on) and the heavy haptic.
final dissolveStartHookProvider = Provider<void Function()>(
  (ref) => () {
    if (ref.read(settingsProvider).audioOn) ref.read(crackleSoundProvider)();
    unawaited(ref.read(dissolveHapticProvider)());
  },
);

/// The overlay layer. Mounted once above the app (see `VesperApp`), it draws every dissolve
/// at the global position of the card it replaces and never takes a tap.
class AshStage extends ConsumerWidget {
  const AshStage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(ashStageProvider);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final events = controller.events;
        if (events.isEmpty) return const SizedBox.shrink();
        return IgnorePointer(
          child: Stack(
            children: [
              for (final event in events)
                AshDissolveOverlay(
                  key: ObjectKey(event),
                  event: event,
                  reduced: reduced,
                  shader: controller.shader,
                  onDone: () => controller.finished(event),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Wraps a card so the sweeper can find it, snapshot it and hide it while it dissolves.
///
/// The card sits in its own [RepaintBoundary]. While it dissolves it keeps its place (the
/// list does not jump) but is not painted.
class DissolveTarget extends ConsumerStatefulWidget {
  const DissolveTarget({required this.cardId, required this.child, super.key});

  final String cardId;
  final Widget child;

  @override
  ConsumerState<DissolveTarget> createState() => _DissolveTargetState();
}

class _DissolveTargetState extends ConsumerState<DissolveTarget> {
  final GlobalKey _boundary = GlobalKey(debugLabel: 'dissolve-target');
  late final AshStageController _controller = ref.read(ashStageProvider);

  @override
  void initState() {
    super.initState();
    _controller.register(widget.cardId, _boundary);
  }

  @override
  void didUpdateWidget(DissolveTarget old) {
    super.didUpdateWidget(old);
    if (old.cardId != widget.cardId) {
      _controller.unregister(old.cardId, _boundary);
      _controller.register(widget.cardId, _boundary);
    }
  }

  @override
  void dispose() {
    _controller.unregister(widget.cardId, _boundary);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    child: RepaintBoundary(key: _boundary, child: widget.child),
    builder: (context, child) => ValueListenableBuilder<double>(
      valueListenable: _controller.collapseOf(widget.cardId),
      builder: (context, collapse, _) => SlotCollapse(
        collapse: collapse,
        child: Visibility(
          visible: !_controller.isHidden(widget.cardId),
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: child!,
        ),
      ),
    ),
  );
}

/// Gives back [collapse] (0 to 1) of its child's height, so the cards below close up behind
/// a card that has turned to ash. The child is laid out at its full size every time (so its
/// own layout never changes); only the space it reports to its parent shrinks. At 0 it is
/// exactly a pass-through, tight constraints included.
class SlotCollapse extends SingleChildRenderObjectWidget {
  const SlotCollapse({required this.collapse, super.child, super.key});

  final double collapse;

  @override
  RenderSlotCollapse createRenderObject(BuildContext context) => RenderSlotCollapse(collapse);

  @override
  void updateRenderObject(BuildContext context, RenderSlotCollapse renderObject) {
    renderObject.collapse = collapse;
  }
}

class RenderSlotCollapse extends RenderProxyBox {
  RenderSlotCollapse(this._collapse);

  double _collapse;

  set collapse(double value) {
    if (value == _collapse) return;
    _collapse = value;
    markNeedsLayout();
  }

  double get _kept => 1 - _collapse.clamp(0.0, 1.0);

  @override
  double computeMinIntrinsicHeight(double width) => super.computeMinIntrinsicHeight(width) * _kept;

  @override
  double computeMaxIntrinsicHeight(double width) => super.computeMaxIntrinsicHeight(width) * _kept;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final full = child?.getDryLayout(constraints) ?? Size.zero;
    return constraints.constrain(Size(full.width, full.height * _kept));
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(Size(child.size.width, child.size.height * _kept));
  }
}
