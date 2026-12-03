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
import '../../app/sections.dart';
import '../../fx/ambient_clock.dart';
import '../../fx/astral_sea_painter.dart';
import '../../fx/dock_fade.dart';
import '../../theme/pressable.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_motion.dart';
import '../../theme/vesper_typography.dart';
import '../inspection/inspection_actions.dart';
import '../search/search_controller.dart';
import '../serendipity/serendipity_bottle.dart';
import '../stream/index_card.dart';
import '../stream/stream_chrome.dart' show SearchField;
import 'astral_camera.dart';
import 'astral_cluster_cards.dart';
import 'astral_cluster_pills.dart';
import 'astral_providers.dart';
import 'astral_scene.dart';
import 'astral_serendipity_pill.dart';
import 'astral_view_toggle.dart';

/// The Astral Sea (spec 04, task 9, Requirement 11): every memory as a star, grouped into
/// constellations that each wear a badge with their topic and size, with people as wax seals and,
/// on a good day, a Serendipity pill.
///
/// The map starts calm: no lines at all. Pick or hover a memory or a person and only its direct
/// connections light up as arcs while everything else dims. The `Clusters` view lists the same
/// constellations as cards, each with a jump to the map.
///
/// Drag or one finger pans, scroll or pinch zooms, the arrow keys pan and `+` and `-` zoom
/// (`0` shows everything). The view is held to the active constellations plus 80 px, and zoom
/// stays between 0.85x and 2.2x (a map too big for that fits at its own lowest zoom). A tap on a
/// star opens a preview of the memory; a tap on the preview opens the inspection view. Typing in
/// the search field highlights the matches and flies to the best one. The selected memory is
/// shared with the stream, so it stays selected when switching.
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
  Size? _lastSize;

  AstralView _view = AstralView.map;

  /// The view was changed by a person, so the new one fades in (the first one does not).
  bool _viewSwitched = false;

  /// The constellation chosen with a filter pill, or null for all.
  int? _activeCluster;

  /// What the pointer is over, and the seal that was tapped (an index into the scene's seals).
  AstralFocus? _hover;
  int? _selectedSeal;

  /// A constellation to centre on as soon as the map is back on screen.
  int? _pendingCluster;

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

  Rect _boundsOf(AstralScene scene) =>
      _activeCluster == null || _activeCluster! >= scene.clusters.length
      ? scene.boundsRect
      : scene.clusterRect(_activeCluster!);

  /// Holds the view to the active constellation (or the whole map).
  void _applyBounds(AstralScene scene) =>
      _camera.setPanBounds(_boundsOf(scene), top: _topClear, bottom: _bottomClear);

  /// Glides the camera to [target]: a jump under reduced motion. While it glides the whole map is
  /// open to it, and afterwards the view is held to the active constellation again.
  void _glide(AstralCameraTarget target, AstralScene scene) {
    _fly.stop();
    if (ref.read(motionPolicyProvider).isReduced) {
      _applyBounds(scene);
      _camera.jumpTo(x: target.x, y: target.y, scale: target.scale);
      return;
    }
    _camera.setPanBounds(scene.boundsRect, top: _topClear, bottom: _bottomClear);
    final fromX = _camera.centerX;
    final fromY = _camera.centerY;
    final fromScale = _camera.scale;
    final to = target.scale.clamp(_camera.minScale, _camera.maxScale);
    final curve = CurvedAnimation(parent: _fly, curve: Curves.easeInOutCubic);
    void tick() {
      final t = curve.value;
      // Zoom on a log scale, so it feels even.
      final s = math.exp(math.log(fromScale) + (math.log(to) - math.log(fromScale)) * t);
      _camera.jumpTo(
        x: fromX + (target.x - fromX) * t,
        y: fromY + (target.y - fromY) * t,
        scale: s,
      );
    }

    _fly
      ..duration = const Duration(milliseconds: 700)
      ..reset();
    _fly.addListener(tick);
    unawaited(
      _fly.forward().whenComplete(() {
        _fly.removeListener(tick);
        curve.dispose();
        if (mounted) _applyBounds(scene);
      }),
    );
  }

  /// Flies to map point ([x], [y]) at [scale], for a search match. It leaves any one
  /// constellation so the match is never out of bounds.
  void _flyTo(double x, double y, double scale, AstralScene scene) {
    if (_activeCluster != null) setState(() => _activeCluster = null);
    _glide((x: x, y: y, scale: scale), scene);
  }

  /// Shows everything at once, and holds the view to the whole map.
  void _fit(AstralScene scene) {
    _fly.stop();
    if (_activeCluster != null && mounted) setState(() => _activeCluster = null);
    _camera.fit(scene.bounds, top: _topClear, bottom: _bottomClear);
  }

  /// A filter pill: glide to constellation [cluster], or to the whole map for null.
  void _selectCluster(int? cluster, AstralScene scene) {
    setState(() {
      _activeCluster = cluster;
      _selectedSeal = null;
    });
    final target = cluster == null
        ? _camera.targetFor(scene.bounds, top: _topClear, bottom: _bottomClear, wholeMap: true)
        : _camera.targetFor(
            scene.clusterBounds(cluster),
            top: _topClear,
            bottom: _bottomClear,
            margin: 40,
          );
    _glide(target, scene);
  }

  /// "Show on map" from a constellation card.
  void _showOnMap(int cluster) {
    setState(() {
      _viewSwitched = true;
      _view = AstralView.map;
      _activeCluster = cluster;
      _pendingCluster = cluster;
    });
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

  /// The seal or star under screen position [at], seals first. A fingertip is about 14 px wide,
  /// whatever the zoom.
  AstralFocus? _hitTest(Offset at, AstralScene scene) {
    for (var i = 0; i < scene.seals.length; i++) {
      final seal = scene.seals[i];
      final center = _camera.toScreen(seal.x, seal.y);
      if ((center - at).distance <= AstralSeaPainter.sealRadius + 6) return AstralFocus.seal(i);
    }
    final map = _camera.toMap(at);
    final hit = scene.starAt(map.dx, map.dy, math.max(14 / _camera.scale, 3));
    return hit == null ? null : AstralFocus.star(hit);
  }

  void _onHover(Offset at, AstralScene scene) {
    final next = _hitTest(at, scene);
    if (next != _hover) setState(() => _hover = next);
  }

  void _onTap(Offset at, AstralScene scene) {
    _mapFocus.requestFocus();
    final hit = _hitTest(at, scene);
    final seal = hit?.seal;
    if (seal != null) {
      // A second tap on the same person opens their dossier; the first picks them.
      if (_selectedSeal == seal) {
        context.go('/dossiers/${scene.seals[seal].id}');
        return;
      }
      ref.read(astralInspectingProvider.notifier).close();
      ref.read(selectedCardIdProvider.notifier).select(null);
      setState(() => _selectedSeal = seal);
      return;
    }
    final star = hit?.star;
    if (star == null) {
      if (_selectedSeal != null) setState(() => _selectedSeal = null);
      return;
    }
    if (_selectedSeal != null) setState(() => _selectedSeal = null);
    final id = scene.ids[star];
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
    // On phones the tab bar covers the bottom of the map: what rests there sits above it.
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
      if (top == _flownTo || current == null || _view != AstralView.map) return;
      final i = current.indexOf[top];
      if (i == null) return;
      _flownTo = top;
      _flyTo(current.xs[i], current.ys[i], math.max(_camera.scale, 1.8), current);
    });

    final highlight = scene == null ? null : _highlightOf(search, scene);
    final matches = highlight?.length ?? 0;
    final live = scene != null && !scene.isEmpty ? scene : null;
    final ready = live != null;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(VesperSections.astralSea.heading, style: type.hero)),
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
        if (ready && !search.active && !bp.isCompact) ...[
          const SizedBox(height: VesperMetrics.s1),
          Text(
            'Each star is a memory and a seal is a person. Pick one to see what it connects to.',
            style: type.caption,
          ),
        ],
      ],
    );
    final searchBox = SearchField(showShortcut: false, focusNode: _searchFocus);
    final toggle = AstralViewToggle(
      view: _view,
      onChanged: (v) => setState(() {
        _viewSwitched = true;
        _view = v;
      }),
    );
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s6, pad, VesperMetrics.s2),
            child: bp.hasSidebar
                // Wide: the title on the left, search and the view toggle beside it, so the map
                // keeps the height.
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: titleBlock),
                      const SizedBox(width: VesperMetrics.s4),
                      SizedBox(width: 320, child: searchBox),
                      if (ready) ...[
                        const SizedBox(width: VesperMetrics.s3),
                        SizedBox(width: 200, child: toggle),
                      ],
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleBlock,
                      const SizedBox(height: VesperMetrics.s3),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: searchBox,
                      ),
                      if (ready) ...[const SizedBox(height: VesperMetrics.s3), toggle],
                    ],
                  ),
          ),
          if (live != null && _view == AstralView.map)
            Padding(
              padding: EdgeInsets.only(left: pad),
              child: AstralClusterPills(
                scene: live,
                active: _activeCluster,
                onSelect: (c) => _selectCluster(c, live),
              ),
            ),
          Expanded(
            // Switching between the map and the cluster cards is a soft 200 ms fade.
            child: EntranceFade(
              key: ValueKey<AstralView>(_view),
              play: _viewSwitched,
              offset: 0,
              duration: VesperMotion.fade,
              child: live == null
                  ? const SizedBox.expand()
                  : _view == AstralView.clusters
                  ? AstralClusterCards(
                      scene: live,
                      bottomPadding: bottomInset,
                      onShowOnMap: _showOnMap,
                      onOpenMemory: (id) {
                        ref.read(selectedCardIdProvider.notifier).select(id);
                        _openSelected(id);
                      },
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final size = constraints.biggest;
                        _camera.attachViewport(size);
                        if (!_fitted) {
                          _fitted = true;
                          _lastSize = size;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _fit(live);
                          });
                        } else if (size != _lastSize) {
                          _lastSize = size;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _applyBounds(live);
                          });
                        }
                        final pending = _pendingCluster;
                        if (pending != null) {
                          _pendingCluster = null;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _selectCluster(pending, live);
                          });
                        }
                        final selectedIndex = selectedId == null ? null : live.indexOf[selectedId];
                        final sealIndex =
                            _selectedSeal != null && _selectedSeal! < live.seals.length
                            ? _selectedSeal
                            : null;
                        final focus =
                            _hover ??
                            (sealIndex != null
                                ? AstralFocus.seal(sealIndex)
                                : (selectedIndex != null ? AstralFocus.star(selectedIndex) : null));
                        final hasPreview =
                            sealIndex != null ||
                            (selectedId != null && live.indexOf.containsKey(selectedId));
                        return Stack(
                          children: [
                            Positioned.fill(
                              child: _MapSurface(
                                camera: _camera,
                                focus: _mapFocus,
                                onKey: _onKey,
                                onTap: (at) => _onTap(at, live),
                                onHover: (at) => _onHover(at, live),
                                onExit: () {
                                  if (_hover != null) setState(() => _hover = null);
                                },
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
                                    'Constellations map: ${live.length} memories in '
                                    '${live.clusters.length} constellations. Arrow keys pan, plus '
                                    'and minus zoom, zero shows everything.',
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: AstralSeaPainter(
                                      scene: live,
                                      camera: _camera,
                                      cache: _cache,
                                      labelStyle: type.label.copyWith(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      countStyle: type.caption.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: VesperColors.textSecondary,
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
                                      focus: focus,
                                      activeCluster: _activeCluster,
                                      reducedMotion: reduced,
                                    ),
                                    size: Size.infinite,
                                  ),
                                ),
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
                                onFit: () => _fit(live),
                              ),
                            ),
                            // The Serendipity pill and the preview share one column, the pill on top,
                            // so neither can cover the other, and both rest above the bottom bar.
                            if (bottle || hasPreview)
                              Positioned(
                                left: pad,
                                right: pad,
                                bottom: bp.isCompact ? 96 : VesperMetrics.s6,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    if (bottle)
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: AstralSerendipityPill(
                                          onOpen: () =>
                                              unawaited(openSerendipityBottle(context, ref)),
                                        ),
                                      ),
                                    if (bottle && hasPreview)
                                      const SizedBox(height: VesperMetrics.s3),
                                    if (sealIndex != null)
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: _SealPreview(
                                          seal: live.seals[sealIndex],
                                          onOpen: () =>
                                              context.go('/dossiers/${live.seals[sealIndex].id}'),
                                          onClose: () => setState(() => _selectedSeal = null),
                                        ),
                                      )
                                    else if (selectedId != null &&
                                        live.indexOf.containsKey(selectedId))
                                      Align(
                                        alignment: Alignment.centerLeft,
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
                                ),
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The gesture, wheel, hover and keyboard surface under the painter.
class _MapSurface extends StatelessWidget {
  const _MapSurface({
    required this.camera,
    required this.focus,
    required this.onKey,
    required this.onTap,
    required this.onHover,
    required this.onExit,
    required this.onScaleStart,
    required this.onScale,
    required this.label,
    required this.child,
  });

  final AstralCamera camera;
  final FocusNode focus;
  final FocusOnKeyEventCallback onKey;
  final void Function(Offset at) onTap;
  final void Function(Offset at) onHover;
  final VoidCallback onExit;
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
          onHover: (event) => onHover(event.localPosition),
          onExit: (_) => onExit(),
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

/// The preview of a picked person: who they are, how many memories mention them, and a way into
/// their dossier. A touch screen has no hover, so picking a seal shows this first.
class _SealPreview extends StatelessWidget {
  const _SealPreview({required this.seal, required this.onOpen, required this.onClose});

  final AstralSeal seal;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final count = seal.stars.length;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VesperColors.surface,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(VesperMetrics.s4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(seal.name, style: type.cardTitle.copyWith(fontSize: 18)),
                    const SizedBox(height: VesperMetrics.s1),
                    Text(
                      count == 1 ? 'Mentioned in 1 memory' : 'Mentioned in $count memories',
                      style: type.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: VesperMetrics.s3),
              QuietButton(label: 'View person', onPressed: onOpen),
              Pressable(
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
            ],
          ),
        ),
      ),
    );
  }
}
