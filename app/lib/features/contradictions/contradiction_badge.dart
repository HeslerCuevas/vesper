import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../fx/phantom_badge.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'contradiction_ghost.dart';
import 'contradiction_providers.dart';

/// The corner badge of a memory that disagrees with an earlier one, and the ghost it reveals
/// (spec 04, task 7.2, Requirements 10.2 and 10.3).
///
/// Shows nothing for a card without an open contradiction. Hovering the badge, or tapping it
/// (and pressing Enter on it), opens the ghost of the earlier memory: beside the card on a wide
/// screen when there is room, below it otherwise and on a phone. The ghost stays while the
/// pointer is on the badge or on the ghost, and a tap on the badge keeps it open until the next
/// tap, Esc, or a tap elsewhere. Dismiss and Resolved settle the contradiction and close it.
class ContradictionBadge extends ConsumerStatefulWidget {
  const ContradictionBadge({required this.cardId, super.key});

  final String cardId;

  static const double ghostWidth = 392;

  @override
  ConsumerState<ContradictionBadge> createState() => _ContradictionBadgeState();
}

class _ContradictionBadgeState extends ConsumerState<ContradictionBadge> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  Timer? _closeTimer;
  bool _badgeHover = false;
  bool _ghostHover = false;
  bool _pinned = false;
  bool _below = false;

  bool get _open => _pinned || _badgeHover || _ghostHover;

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  void _sync() {
    _closeTimer?.cancel();
    if (_open) {
      _chooseSide();
      if (!_portal.isShowing) _portal.show();
      setState(() {});
    } else if (_portal.isShowing) {
      // A short grace period, so the pointer can cross from the badge to the ghost.
      _closeTimer = Timer(const Duration(milliseconds: 220), () {
        if (mounted && !_open && _portal.isShowing) {
          _portal.hide();
          setState(() {});
        }
      });
    }
  }

  void _chooseSide() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final compact = Breakpoint.of(context).isCompact;
    final screen = MediaQuery.sizeOf(context);
    final right = box.localToGlobal(Offset(box.size.width, 0)).dx;
    final room = screen.width - right - VesperMetrics.s4;
    _below = compact || room < ContradictionBadge.ghostWidth + VesperMetrics.s6;
  }

  void _close() {
    _closeTimer?.cancel();
    _pinned = false;
    _badgeHover = false;
    _ghostHover = false;
    if (_portal.isShowing) _portal.hide();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(contradictionBadgesProvider.select((m) => m[widget.cardId]));
    if (list == null || list.isEmpty) {
      // The contradiction was settled while the ghost was open.
      if (_portal.isShowing) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _close());
      }
      return const SizedBox.shrink();
    }
    final contradiction = list.first;
    final more = list.length - 1;

    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: Alignment.bottomRight,
        followerAnchor: _below ? Alignment.topRight : Alignment.bottomLeft,
        offset: _below
            ? const Offset(0, VesperMetrics.s3)
            : const Offset(VesperMetrics.s6, VesperMetrics.s2),
        child: Align(
          alignment: _below ? Alignment.topRight : Alignment.bottomLeft,
          child: TapRegion(
            groupId: this,
            onTapOutside: (_) => _close(),
            child: MouseRegion(
              onEnter: (_) {
                _ghostHover = true;
                _sync();
              },
              onExit: (_) {
                _ghostHover = false;
                _sync();
              },
              child: Focus(
                onKeyEvent: (node, event) {
                  if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
                    _close();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: math.min(
                      ContradictionBadge.ghostWidth,
                      MediaQuery.sizeOf(context).width - 2 * VesperMetrics.s4,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ContradictionGhost(
                        contradiction: contradiction,
                        driftFrom: _below ? const Offset(0, -8) : const Offset(-12, 0),
                        onSettled: _close,
                      ),
                      if (more > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: VesperMetrics.s2),
                          child: Text(
                            more == 1 ? '1 more disagreement' : '$more more disagreements',
                            style: VesperTypography.of(context).caption,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child: CompositedTransformTarget(
        link: _link,
        child: TapRegion(
          groupId: this,
          child: MouseRegion(
            onEnter: (_) {
              _badgeHover = true;
              _sync();
            },
            onExit: (_) {
              _badgeHover = false;
              _sync();
            },
            child: Pressable(
              onTap: () {
                _pinned = !_pinned;
                _sync();
              },
              radius: VesperMetrics.radiusControl,
              semanticLabel: 'This memory disagrees with an earlier one. Show the earlier memory.',
              builder: (context, state) => SizedBox.square(
                dimension: VesperMetrics.iconButton,
                child: Center(
                  child: PhantomBadge(emphasized: state.hovered || state.focused || _open),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
