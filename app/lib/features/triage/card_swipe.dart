import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/motion.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_providers.dart';
import '../expiry/expiry_controls.dart';
import '../stream/card_view_model.dart';
import 'triage_actions.dart';

/// Touch triage for a card (spec 03, task 7, Requirement 8.1): swipe it right to pin or
/// unpin, swipe it left to reveal a tray with `Done`, `Snooze` and `Expire`.
///
/// - Only touch and stylus move the card; a mouse drag never does (a mouse has hover controls
///   and the keyboard keys instead).
/// - Pulling right past [pinThreshold] and letting go pins or unpins, and the card slides
///   back. Pulling left past [openThreshold] (or flicking) holds the card open on the tray
///   until a button is pressed or the card is tapped.
/// - Crossing either threshold gives one `selectionClick` haptic tick, and crossing it back
///   gives another.
/// - `Done` marks the card's first open task done, `Snooze` moves it a day later, `Expire`
///   opens the expiry presets. `Done` and `Snooze` are dimmed on a card with no open task.
/// - The same actions are offered to screen readers as custom actions.
///
/// It sits outside the card's dissolve snapshot, so the tray never ends up in the ash.
class CardSwipe extends ConsumerStatefulWidget {
  const CardSwipe({required this.cardId, required this.child, super.key});

  final String cardId;
  final Widget child;

  /// Pull right this far (dp) to pin or unpin on release.
  static const double pinThreshold = 88;

  /// Pull left this far (dp) to hold the tray open on release.
  static const double openThreshold = 56;

  /// Width of one tray button, and so of the tray (three buttons).
  static const double buttonWidth = 76;
  static const double trayWidth = buttonWidth * 3;

  /// A fling faster than this (dp/s) opens or pins regardless of distance.
  static const double flingVelocity = 700;

  @override
  ConsumerState<CardSwipe> createState() => _CardSwipeState();
}

class _CardSwipeState extends ConsumerState<CardSwipe> with SingleTickerProviderStateMixin {
  late final AnimationController _settle = AnimationController(vsync: this)
    ..addListener(() => setState(() => _dx = _from + (_to - _from) * _settle.value));

  double _dx = 0;
  double _from = 0;
  double _to = 0;
  bool _pastPin = false;
  bool _pastOpen = false;

  /// The tray is held open.
  bool get _open => _to == -CardSwipe.trayWidth && !_dragging;
  bool _dragging = false;

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _tick() => ref.read(selectionHapticProvider)();

  void _animateTo(double target) {
    final reduced = ref.read(motionPolicyProvider).isReduced;
    _from = _dx;
    _to = target;
    if (reduced || _from == _to) {
      setState(() => _dx = target);
      return;
    }
    _settle
      ..duration = VesperMetrics.standard
      ..value = 0
      ..animateTo(1, curve: VesperMetrics.microCurve);
  }

  void _start(DragStartDetails details) {
    _settle.stop();
    _dragging = true;
    _from = _to = _dx;
    _pastPin = _dx >= CardSwipe.pinThreshold;
    _pastOpen = _dx <= -CardSwipe.openThreshold;
  }

  void _update(DragUpdateDetails details) {
    // A little resistance past the ends, so the card never leaves its place entirely.
    var next = _dx + details.delta.dx;
    if (next > CardSwipe.pinThreshold + 40) next = CardSwipe.pinThreshold + 40;
    if (next < -CardSwipe.trayWidth) next = -CardSwipe.trayWidth;
    final pastPin = next >= CardSwipe.pinThreshold;
    final pastOpen = next <= -CardSwipe.openThreshold;
    if (pastPin != _pastPin || pastOpen != _pastOpen) _tick();
    _pastPin = pastPin;
    _pastOpen = pastOpen;
    setState(() => _dx = next);
  }

  Future<void> _end(DragEndDetails details) async {
    _dragging = false;
    final velocity = details.velocity.pixelsPerSecond.dx;
    final pin = _dx >= CardSwipe.pinThreshold || (_dx > 24 && velocity > CardSwipe.flingVelocity);
    final open =
        _dx <= -CardSwipe.openThreshold || (_dx < -16 && velocity < -CardSwipe.flingVelocity);
    if (pin) {
      _animateTo(0);
      await ref.read(cardTriageProvider).togglePin(widget.cardId);
    } else if (open) {
      _animateTo(-CardSwipe.trayWidth);
    } else {
      _animateTo(0);
    }
    _pastPin = false;
    _pastOpen = false;
  }

  void _close() => _animateTo(0);

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final triage = ref.read(cardTriageProvider);
    final pinned = ref.watch(
      cardViewModelProvider(widget.cardId).select((vm) => vm?.isPinned ?? false),
    );
    final showTray = _dx < 0;
    final showPin = _dx > 0;

    // While the tray is open the card is only a way to close it: it never opens the memory.
    // The closing layer moves with the card, so it never covers the tray's buttons.
    final content = _open
        ? Stack(
            fit: StackFit.passthrough,
            children: [
              AbsorbPointer(child: widget.child),
              Positioned.fill(
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _close),
              ),
            ],
          )
        : widget.child;
    final card = Transform.translate(offset: Offset(_dx, 0), child: content);

    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: pinned ? 'Unpin' : 'Pin'): () =>
            triage.togglePin(widget.cardId),
        if (triage.hasOpenTask(widget.cardId)) ...{
          const CustomSemanticsAction(label: 'Mark first task done'): () =>
              triage.markFirstTaskDone(widget.cardId),
          const CustomSemanticsAction(label: 'Snooze first task a day'): () =>
              triage.snoozeFirstTask(widget.cardId),
        },
      },
      child: RawGestureDetector(
        behavior: HitTestBehavior.translucent,
        gestures: {
          HorizontalDragGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<HorizontalDragGestureRecognizer>(
                () => HorizontalDragGestureRecognizer(
                  supportedDevices: const {PointerDeviceKind.touch, PointerDeviceKind.stylus},
                ),
                (recognizer) => recognizer
                  ..onStart = _start
                  ..onUpdate = _update
                  ..onEnd = _end,
              ),
        },
        // A card pulled aside slides under its own edge instead of over the page margin or
        // the next card. At rest nothing is clipped (no extra cost for 200 cards).
        child: ClipRRect(
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          clipBehavior: _dx == 0 ? Clip.none : Clip.antiAlias,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              if (showPin)
                Positioned.fill(
                  child: _PinHint(pinned: pinned, ready: _dx >= CardSwipe.pinThreshold, type: type),
                ),
              if (showTray)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _Tray(
                      cardId: widget.cardId,
                      width: CardSwipe.trayWidth,
                      onDone: _closeAfter(triage.markFirstTaskDone),
                      onSnooze: _closeAfter(triage.snoozeFirstTask),
                      onExpire: (anchor) async {
                        _close();
                        await showExpiryMenu(anchor, ref, widget.cardId);
                      },
                    ),
                  ),
                ),
              card,
            ],
          ),
        ),
      ),
    );
  }

  VoidCallback _closeAfter(Future<bool> Function(String id) action) => () {
    _close();
    action(widget.cardId);
  };
}

/// What shows behind the card as it is pulled right: the pin, in terracotta.
class _PinHint extends StatelessWidget {
  const _PinHint({required this.pinned, required this.ready, required this.type});

  final bool pinned;
  final bool ready;
  final VesperTypography type;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: VesperColors.elevated,
      borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
      border: Border.all(color: VesperColors.hairline),
    ),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: VesperMetrics.s5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              pinned ? VesperIcons.unpin : VesperIcons.pin,
              size: VesperMetrics.iconMedium,
              color: ready ? VesperColors.accent : VesperColors.textSecondary,
            ),
            const SizedBox(width: VesperMetrics.s2),
            Text(
              pinned ? 'Unpin' : 'Pin',
              style: type.label.copyWith(
                color: ready ? VesperColors.accentText : VesperColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The three buttons behind a card pulled left.
class _Tray extends ConsumerWidget {
  const _Tray({
    required this.cardId,
    required this.width,
    required this.onDone,
    required this.onSnooze,
    required this.onExpire,
  });

  final String cardId;
  final double width;
  final VoidCallback onDone;
  final VoidCallback onSnooze;
  final void Function(BuildContext anchor) onExpire;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTask = ref.watch(
      cardActionRowsProvider(cardId).select((rows) => rows.any((r) => r.isOpen)),
    );
    return ClipRect(
      child: Align(
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: VesperColors.elevated,
              borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
              border: Border.all(color: VesperColors.hairline),
            ),
            child: Row(
              children: [
                _TrayButton(
                  icon: VesperIcons.done,
                  label: 'Done',
                  enabled: hasTask,
                  onPressed: onDone,
                ),
                _TrayButton(
                  icon: VesperIcons.snooze,
                  label: 'Snooze',
                  enabled: hasTask,
                  onPressed: onSnooze,
                ),
                Builder(
                  builder: (anchor) => _TrayButton(
                    icon: VesperIcons.expiry,
                    label: 'Expire',
                    enabled: true,
                    onPressed: () => onExpire(anchor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrayButton extends StatelessWidget {
  const _TrayButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final color = enabled
        ? VesperColors.textPrimary
        : VesperColors.textSecondary.withValues(alpha: 0.5);
    return SizedBox(
      width: CardSwipe.buttonWidth,
      child: Pressable(
        onTap: enabled ? onPressed : null,
        semanticLabel: label,
        radius: VesperMetrics.radiusCard,
        builder: (context, state) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: VesperMetrics.iconMedium, color: color),
              const SizedBox(height: VesperMetrics.s1),
              Text(label, style: type.caption.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
