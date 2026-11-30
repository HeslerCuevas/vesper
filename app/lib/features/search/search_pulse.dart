import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../fx/result_rect_registry.dart';
import '../../theme/vesper_metrics.dart';

/// Which result card is pulsing, and whether it is in the lit half of the pulse.
@immutable
class PulseState {
  const PulseState(this.cardId, {required this.lit});

  final String cardId;
  final bool lit;
}

/// The pulse a card gives when an answer's `[n]` badge sends the reader to it (spec 04, task
/// 5.3): the card steps up to the `elevated` surface, back down, and up once more, the way a
/// hovered card does. No outline, no glow. Reduced motion holds it lit for a moment instead.
class SearchPulse extends Notifier<PulseState?> {
  Timer? _timer;

  /// Beats of the pulse, in milliseconds: lit, dark, lit, then done.
  static const beats = [350, 250, 350];

  /// How long the card stays lit under reduced motion.
  static const reducedHold = Duration(milliseconds: 1200);

  @override
  PulseState? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void pulse(String cardId) {
    _timer?.cancel();
    state = PulseState(cardId, lit: true);
    if (ref.read(motionPolicyProvider).isReduced) {
      _timer = Timer(reducedHold, () => state = null);
      return;
    }
    var beat = 0;
    void next() {
      if (!ref.mounted) return;
      if (beat >= beats.length) {
        state = null;
        return;
      }
      state = PulseState(cardId, lit: beat.isEven);
      _timer = Timer(Duration(milliseconds: beats[beat++]), next);
    }

    next();
  }
}

final searchPulseProvider = NotifierProvider<SearchPulse, PulseState?>(SearchPulse.new);

/// Scrolls the results to card [cardId] and pulses it.
///
/// Results are built lazily, so a card far down may not exist yet: the list is moved a screen at
/// a time until it does, then the card is brought into view.
Future<void> scrollToResultCard(BuildContext context, WidgetRef ref, String cardId) async {
  final registry = ref.read(resultRectRegistryProvider);
  final position = Scrollable.maybeOf(context)?.position;
  final reduced = ref.read(motionPolicyProvider).isReduced;

  for (var attempt = 0; attempt < 12; attempt++) {
    final box = registry.boxOf(cardId);
    if (box != null) {
      final duration = reduced ? Duration.zero : VesperMetrics.standard;
      box.showOnScreen(duration: duration, curve: VesperMetrics.standardCurve);
      // Let the scroll finish before the card pulses.
      if (duration > Duration.zero) await Future<void>.delayed(duration);
      break;
    }
    if (position == null || position.pixels >= position.maxScrollExtent) break;
    position.jumpTo(
      (position.pixels + position.viewportDimension * 0.7).clamp(0.0, position.maxScrollExtent),
    );
    await WidgetsBinding.instance.endOfFrame;
  }
  ref.read(searchPulseProvider.notifier).pulse(cardId);
}
