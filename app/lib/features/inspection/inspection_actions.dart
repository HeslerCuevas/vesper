import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../app/motion.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../services/sound/sound_engine.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../stream/stream_providers.dart';
import 'inspection_sheet.dart';

/// The soft paper whisper that plays when a memory opens (REQ-POL-01). The caller checks the
/// Sound setting; the engine is muted as well while the setting is off.
final whisperSoundProvider = Provider<void Function()>(
  (ref) =>
      () => ref.read(soundEngineProvider).play(Sfx.whisper),
);

/// The card after (+1) or before (-1) [current] in [ids], or null at either end. With no
/// current card, stepping forward opens the first and stepping back opens nothing.
String? neighborCardId(List<String> ids, String? current, int delta) {
  if (ids.isEmpty) return null;
  final at = current == null ? -1 : ids.indexOf(current);
  if (at == -1) return delta > 0 ? ids.first : null;
  final next = at + delta;
  return next < 0 || next >= ids.length ? null : ids[next];
}

/// Opening, stepping through and closing memories, the same way on every layout (spec 03,
/// task 2.1 and 2.5): a right-hand pane on desktop, a draggable sheet on tablets and a
/// full-screen route on phones.
class InspectionActions {
  InspectionActions(this._ref);

  final Ref _ref;

  /// Opens memory [id] the way this layout reads it: the persistent pane on desktop (the
  /// selection is the whole job), a sheet on tablets, a route on phones.
  void open(BuildContext context, String id) {
    _opened(id, whisper: true);
    switch (Breakpoint.of(context)) {
      case Breakpoint.compact:
        context.push('/card/$id');
      case Breakpoint.medium:
        _showSheet(context, id);
      case Breakpoint.expanded:
      case Breakpoint.large:
        break;
    }
  }

  /// Opens memory [id] without a widget in hand (a search hit, the audio player). Uses the
  /// root navigator's context to pick the layout.
  void openById(String id) {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      open(context, id);
    } else {
      _opened(id, whisper: true);
    }
  }

  /// Moves to the previous (-1) or next (+1) card of the stream the user is looking at.
  /// Does nothing at either end or when no memory is open.
  void step(BuildContext context, int delta) {
    final current = _ref.read(selectedCardIdProvider);
    if (current == null) return;
    final ids = [
      for (final c in _ref.read(visibleCardsProvider).value ?? const <MemoryCard>[]) c.id,
    ];
    // A memory opened from another tab is not in this list: fall back to every card.
    final order = ids.contains(current)
        ? ids
        : [for (final c in _ref.read(allCardsProvider).value ?? const <MemoryCard>[]) c.id];
    final next = neighborCardId(order, current, delta);
    if (next == null) return;
    _opened(next, whisper: false);
    if (Breakpoint.of(context).isCompact) {
      final router = _ref.read(routerProvider);
      if (router.state.uri.path.startsWith('/card/')) router.pushReplacement('/card/$next');
    }
  }

  /// Esc: closes whatever is open. Returns whether anything was.
  bool close() {
    final navigator = rootNavigatorKey.currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
      _ref.read(selectedCardIdProvider.notifier).select(null);
      return true;
    }
    if (_ref.read(selectedCardIdProvider) != null) {
      _ref.read(selectedCardIdProvider.notifier).select(null);
      return true;
    }
    return false;
  }

  /// A memory was opened: it counts as an interaction, which resets its decay (spec 01,
  /// 7.7 and spec 03, 2.6), and the whisper plays when audio is on.
  void _opened(String id, {required bool whisper}) {
    unawaited(_ref.read(cardRepositoryProvider).touch(id));
    _ref.read(selectedCardIdProvider.notifier).select(id);
    if (whisper && _ref.read(settingsProvider).audioOn) _ref.read(whisperSoundProvider)();
  }

  void _showSheet(BuildContext context, String id) {
    final reduced = _ref.read(motionPolicyProvider).isReduced;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: VesperColors.surface,
        barrierColor: VesperColors.scrim,
        sheetAnimationStyle: AnimationStyle(
          duration: reduced ? Duration.zero : VesperMetrics.standard,
          reverseDuration: reduced ? Duration.zero : VesperMetrics.standard,
          curve: VesperMetrics.standardCurve,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(VesperMetrics.radiusCard)),
          side: BorderSide(color: VesperColors.hairline),
        ),
        builder: (sheet) => InspectionSheet(initialId: id),
      ).then((_) {
        // Dismissed by a swipe, a tap outside or Esc: nothing stays selected.
        if (_ref.read(selectedCardIdProvider) != null) {
          _ref.read(selectedCardIdProvider.notifier).select(null);
        }
      }),
    );
  }
}

final inspectionActionsProvider = Provider<InspectionActions>(InspectionActions.new);
