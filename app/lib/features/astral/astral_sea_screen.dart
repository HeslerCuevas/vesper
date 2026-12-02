import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../fx/ambient_clock.dart';
import '../../fx/astral_sea_painter.dart';
import '../../fx/dock_fade.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../inspection/inspection_actions.dart';
import '../search/search_controller.dart';
import '../serendipity/serendipity_bottle.dart';
import '../stream/index_card.dart';
import '../stream/stream_chrome.dart' show SearchField;
import 'astral_camera.dart';
import 'astral_providers.dart';
import 'astral_scene.dart';

/// The Astral Sea (spec 04, task 9, Requirement 11): every memory as a star, grouped into softly
/// pulsing constellations, with threads, dossier seals and, on a good day, a bottle on the shore.
///
/// Drag or one finger pans, scroll or pinch zooms, the arrow keys pan and `+` and `-` zoom
/// (`0` shows everything). A tap on a star opens a preview of the memory; a tap on the preview
/// opens the inspection view. Typing in the search field highlights the matches and flies to the
/// best one. The selected memory is shared with the stream, so it stays selected when switching.
class AstralSeaScreen extends ConsumerStatefulWidget {
  const AstralSeaScreen({super.key});

  @override
  ConsumerState<AstralSeaScreen> createState() => _AstralSeaScreenState();
}

class _AstralSeaScreenState extends ConsumerState<AstralSeaScreen>
    with SingleTickerProviderStateMixin {
  final AstralCamera _camera = AstralCamera();
  final AstralPaintCache _cache = AstralPaintCache();
  final FocusNode _mapFocus = FocusNode(debugLabel: 'astral map');
  final FocusNode _searchFocus = FocusNode(debugLabel: 'astral search');
  late final AnimationController _fly = AnimationController(vsync: this);

  bool _fitted = false;
  double _lastScale = 1;

  // Room kept free of stars: under the top fade, and above the phone's tab bar (set in build).
  static const double _edgeGap = 16;
  double _topClear = TopFade.defaultHeight + _edgeGap;
  double _bottomClear = _edgeGap;

  // The search highlight, remembered for the results and scene it was computed for.
  List<SearchResult>? _highlightFor;
  AstralScene? _highlightScene;
  Set<int>? _highlight;
  String? _flownTo;

  @override
  void dispose() {
    _fly.dispose();
    _camera.dispose();
    _cache.dispose();
    _mapFocus.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- camera

  /// Moves the camera to map point ([x], [y]) at [scale]: a glide, or a jump under reduced motion.
  void _flyTo(double x, double y, double scale) {
    _fly.stop();
    final target = scale.clamp(_camera.minScale, _camera.maxScale);
    if (ref.read(motionPolicyProvider).isReduced) {
      _camera.jumpTo(x: x, y: y, scale: target);
      return;
    }
    final fromX = _camera.centerX;
    final fromY = _camera.centerY;
    final fromScale = _camera.scale;
    final curve = CurvedAnimation(parent: _fly, curve: Curves.easeInOutCubic);
    void tick() {
      final t = curve.value;
      // Zoom on a log scale, so it feels even.
      final s = math.exp(math.log(fromScale) + (math.log(target) - math.log(fromScale)) * t);
      _camera.jumpTo(x: fromX + (x - fromX) * t, y: fromY + (y - fromY) * t, scale: s);
    }

    _fly
      ..duration = const Duration(milliseconds: 700)
      ..reset();
    _fly.addListener(tick);
    unawaited(
      _fly.forward().whenComplete(() {
        _fly.removeListener(tick);
        curve.dispose();
      }),
    );
  }

  void _fit(AstralScene scene) {
    _fly.stop();
    _camera.fit(scene.bounds, top: _topClear, bottom: _bottomClear);
  }

  // ---------------------------------------------------------------- input

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isMetaPressed || keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final step = keyboard.isShiftPressed ? 240.0 : 80.0;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _camera.panByScreen(Offset(step, 0));
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _camera.panByScreen(Offset(-step, 0));
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _camera.panByScreen(Offset(0, step));
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _camera.panByScreen(Offset(0, -step));
    } else if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd) {
      _camera.zoomBy(1.25);
    } else if (key == LogicalKeyboardKey.minus || key == LogicalKeyboardKey.numpadSubtract) {
      _camera.zoomBy(1 / 1.25);
    } else if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
      final scene = ref.read(astralSceneProvider);
      if (scene != null) _fit(scene);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _onTap(Offset at, AstralScene scene, Size size) {
    _mapFocus.requestFocus();
    for (var i = 0; i < scene.seals.length; i++) {
      final seal = scene.seals[i];
      final center = _camera.toScreen(seal.x, seal.y);
      if ((center - at).distance <= AstralSeaPainter.sealRadius + 6) {
        context.go('/dossiers/${seal.id}');
        return;
      }
    }
    final map = _camera.toMap(at);
    // A fingertip is about 14 px wide, whatever the zoom.
    final hit = scene.starAt(map.dx, map.dy, math.max(14 / _camera.scale, 3));
    if (hit == null) return;
    final id = scene.ids[hit];
    if (ref.read(selectedCardIdProvider) != id) {
      ref.read(astralInspectingProvider.notifier).close();
      ref.read(selectedCardIdProvider.notifier).select(id);
    }
  }

  void _openSelected(String id) {
    ref.read(astralInspectingProvider.notifier).open();
    ref.read(inspectionActionsProvider).open(context, id);
  }

  // ---------------------------------------------------------------- build

  Set<int>? _highlightOf(SearchState search, AstralScene scene) {
    if (!search.active) return null;
    if (identical(_highlightFor, search.results) && identical(_highlightScene, scene)) {
      return _highlight;
    }
    _highlightFor = search.results;
    _highlightScene = scene;
    return _highlight = {for (final r in search.results) ?scene.indexOf[r.cardId]};
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final bp = Breakpoint.of(context);
    final scene = ref.watch(astralSceneProvider);
    final search = ref.watch(searchControllerProvider);
    final selectedId = ref.watch(selectedCardIdProvider);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    final bottle = ref.watch(serendipityBottleVisibleProvider);
    final pad = bp.isCompact ? VesperMetrics.s4 : VesperMetrics.s10;
    // On phones the tab bar covers the bottom of the map: the bottle rests above it.
    final bottomInset = bp.isCompact ? 96.0 : 0.0;
    _topClear = TopFade.defaultHeight + _edgeGap;
    _bottomClear = bottomInset + VesperMetrics.s6;

    // Typing flies to the best match, once per new best match.
    ref.listen(searchControllerProvider, (_, next) {
      final current = ref.read(astralSceneProvider);
      if (!next.active || next.results.isEmpty) {
        _flownTo = null;
        return;
      }
      final top = next.results.first.cardId;
      if (top == _flownTo || current == null) return;
      final i = current.indexOf[top];
      if (i == null) return;
      _flownTo = top;
      _flyTo(current.xs[i], current.ys[i], math.max(_camera.scale, 1.8));
    });

    final highlight = scene == null ? null : _highlightOf(search, scene);
    final matches = highlight?.length ?? 0;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s6, pad, VesperMetrics.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text('Astral Sea', style: type.hero)),
                const SizedBox(height: VesperMetrics.s1),
                Text(
                  scene == null
                      ? 'Charting your memories.'
                      : search.active
                      ? (matches == 0
                            ? 'Nothing matches that yet.'
                            : '$matches ${matches == 1 ? 'memory matches' : 'memories match'}.')
                      : scene.isEmpty
                      ? 'Your memories will gather here once you keep some.'
                      : '${scene.length} ${scene.length == 1 ? 'memory' : 'memories'} in '
                            '${scene.clusters.length} '
                            '${scene.clusters.length == 1 ? 'constellation' : 'constellations'}.',
                  style: type.body,
                ),
                // What a stranger is looking at: a map has no legend until it is said.
                if (scene != null && !scene.isEmpty && !search.active) ...[
                  const SizedBox(height: VesperMetrics.s1),
                  Text(
                    'Each dot is a memory, and nearby dots are related. A seal is a person.',
                    style: type.caption,
                  ),
                ],
                const SizedBox(height: VesperMetrics.s3),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SearchField(showShortcut: false, focusNode: _searchFocus),
                ),
              ],
            ),
          ),
          Expanded(
            child: scene == null || scene.isEmpty
                ? const SizedBox.expand()
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      _camera.attachViewport(size);
                      if (!_fitted) {
                        _fitted = true;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _fit(scene);
                        });
                      }
                      final selectedIndex = selectedId == null ? null : scene.indexOf[selectedId];
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: _MapSurface(
                              camera: _camera,
                              focus: _mapFocus,
                              onKey: _onKey,
                              onTap: (at) => _onTap(at, scene, size),
                              onScaleStart: () {
                                _fly.stop();
                                _lastScale = 1;
                              },
                              onScale: (details) {
                                _camera.panByScreen(details.focalPointDelta);
                                if (details.scale != 1) {
                                  _camera.zoomAt(
                                    details.localFocalPoint,
                                    details.scale / _lastScale,
                                  );
                                  _lastScale = details.scale;
                                }
                              },
                              label:
                                  'Astral Sea map: ${scene.length} memories in '
                                  '${scene.clusters.length} constellations. Arrow keys pan, plus '
                                  'and minus zoom, zero shows everything.',
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: AstralSeaPainter(
                                    scene: scene,
                                    camera: _camera,
                                    cache: _cache,
                                    labelStyle: type.body.copyWith(
                                      fontFamily: type.cardTitle.fontFamily,
                                      fontStyle: FontStyle.italic,
                                      fontSize: 14,
                                    ),
                                    captionStyle: type.caption,
                                    sealStyle: type.cardTitle.copyWith(
                                      fontSize: 12,
                                      height: 1,
                                      fontWeight: FontWeight.w600,
                                      color: VesperColors.onAccentFill,
                                    ),
                                    clock: reduced ? null : AmbientClockScope.maybeOf(context),
                                    highlight: highlight,
                                    selected: selectedIndex,
                                    bottle: bottle ? const AstralBottle() : null,
                                    bottomInset: bottomInset,
                                    reducedMotion: reduced,
                                  ),
                                  size: Size.infinite,
                                ),
                              ),
                            ),
                          ),
                          // The bottle is painted, so this is what a keyboard, a screen reader and a
                          // tap find.
                          if (bottle)
                            Positioned.fromRect(
                              rect: AstralBottle.restingRect(
                                size,
                                bottomInset: bottomInset,
                              ).inflate(6),
                              child: Pressable(
                                onTap: () => unawaited(openSerendipityBottle(context, ref)),
                                semanticLabel: "Today's Serendipity pairing",
                                radius: VesperMetrics.radiusControl,
                                builder: (context, state) => const SizedBox.expand(),
                              ),
                            ),
                          // Stars thin out under the header instead of running into it.
                          const Positioned(top: 0, left: 0, right: 0, child: TopFade()),
                          Positioned(
                            top: VesperMetrics.s2,
                            right: pad,
                            child: _ZoomControls(
                              onIn: () => _camera.zoomBy(1.4),
                              onOut: () => _camera.zoomBy(1 / 1.4),
                              onFit: () => _fit(scene),
                            ),
                          ),
                          if (selectedId != null && scene.indexOf.containsKey(selectedId))
                            Positioned(
                              left: pad,
                              bottom: bp.isCompact ? 96 : VesperMetrics.s6,
                              child: _Preview(
                                cardId: selectedId,
                                onOpen: () => _openSelected(selectedId),
                                onClose: () {
                                  ref.read(astralInspectingProvider.notifier).close();
                                  ref.read(selectedCardIdProvider.notifier).select(null);
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// The gesture, wheel and keyboard surface under the painter.
class _MapSurface extends StatelessWidget {
  const _MapSurface({
    required this.camera,
    required this.focus,
    required this.onKey,
    required this.onTap,
    required this.onScaleStart,
    required this.onScale,
    required this.label,
    required this.child,
  });

  final AstralCamera camera;
  final FocusNode focus;
  final FocusOnKeyEventCallback onKey;
  final void Function(Offset at) onTap;
  final VoidCallback onScaleStart;
  final void Function(ScaleUpdateDetails details) onScale;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    child: Focus(
      focusNode: focus,
      onKeyEvent: onKey,
      child: Listener(
        onPointerSignal: (event) {
          if (event is PointerScrollEvent) {
            // One wheel notch (about 100) zooms by roughly 16%.
            camera.zoomAt(event.localPosition, math.exp(-event.scrollDelta.dy * 0.0015));
          }
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => onTap(details.localPosition),
            onScaleStart: (_) => onScaleStart(),
            onScaleUpdate: onScale,
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({required this.onIn, required this.onOut, required this.onFit});

  final VoidCallback onIn;
  final VoidCallback onOut;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _MapButton(icon: VesperIcons.zoomIn, label: 'Zoom in', onTap: onIn),
      const SizedBox(height: VesperMetrics.s2),
      _MapButton(icon: VesperIcons.zoomOut, label: 'Zoom out', onTap: onOut),
      const SizedBox(height: VesperMetrics.s2),
      _MapButton(icon: VesperIcons.fitMap, label: 'Show everything', onTap: onFit),
    ],
  );
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (context, state) => AnimatedContainer(
      duration: VesperMetrics.micro,
      width: VesperMetrics.iconButton,
      height: VesperMetrics.iconButton,
      decoration: BoxDecoration(
        color: state.hovered ? VesperColors.elevated : VesperColors.surface,
        borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
        border: Border.all(color: VesperColors.hairline),
      ),
      child: Icon(icon, size: VesperMetrics.iconSmall, color: VesperColors.textPrimary),
    ),
  );
}

/// The preview of the tapped star: the memory as an index card. Tapping the card opens it in full.
class _Preview extends StatelessWidget {
  const _Preview({required this.cardId, required this.onOpen, required this.onClose});

  final String cardId;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 340),
    child: Stack(
      children: [
        IndexCard(cardId: cardId, onTap: onOpen),
        Positioned(
          top: VesperMetrics.s1,
          right: VesperMetrics.s1,
          child: Pressable(
            onTap: onClose,
            semanticLabel: 'Close preview',
            builder: (context, state) => const SizedBox.square(
              dimension: 28,
              child: Icon(
                VesperIcons.close,
                size: VesperMetrics.iconSmall,
                color: VesperColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
