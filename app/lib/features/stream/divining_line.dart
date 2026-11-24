import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/motion.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_typography.dart';

/// The only sign that a card is still being digested: one quiet sentence-case line in
/// muted stone (spec 02 task 3.2, GR-02). It is not a badge, a pill or a shimmer bar,
/// and it disappears when the card is indexed.
///
/// It breathes slowly. The breath only ever brightens the line from its resting muted
/// stone toward the primary text color, never dimmer, so the line stays above 4.5:1
/// contrast at every moment (GR-05). With reduced motion it is simply still.
class DiviningLine extends ConsumerStatefulWidget {
  const DiviningLine({super.key});

  /// The words. Three plain dots, not the single ellipsis glyph, so the copy is the
  /// same in every font.
  static const label = 'Divining...';

  /// One full breath (in and out).
  static const period = Duration(seconds: 4);

  @override
  ConsumerState<DiviningLine> createState() => _DiviningLineState();
}

class _DiviningLineState extends ConsumerState<DiviningLine> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DiviningLine.period ~/ 2,
  );

  bool _running = false;

  void _sync(bool reduced) {
    if (reduced && _running) {
      _controller
        ..stop()
        ..value = 0;
      _running = false;
    } else if (!reduced && !_running) {
      _controller.repeat(reverse: true);
      _running = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    _sync(reduced);
    final style = VesperTypography.of(context).caption;
    return Semantics(
      liveRegion: false,
      label: 'Still being digested',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final breath = Curves.easeInOut.transform(_controller.value) * 0.5;
          return Text(
            DiviningLine.label,
            style: style.copyWith(
              color: Color.lerp(VesperColors.textSecondary, VesperColors.textPrimary, breath),
            ),
          );
        },
      ),
    );
  }
}
