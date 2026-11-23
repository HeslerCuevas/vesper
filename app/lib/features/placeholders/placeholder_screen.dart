import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// A quiet stand-in for a section that arrives in a later phase.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({required this.title, required this.line, super.key});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final bp = Breakpoint.of(context);
    final pad = bp.isCompact ? VesperMetrics.s4 : VesperMetrics.s10;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s12, pad, 0),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.hero),
                const SizedBox(height: VesperMetrics.s2),
                Text(line, style: type.body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
