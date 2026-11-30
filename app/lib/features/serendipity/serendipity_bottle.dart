import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/motion.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import 'serendipity_card.dart';

export 'serendipity_providers.dart' show serendipityBottleVisibleProvider;

/// Opens the pairing the bottle carries, as a sheet over the map (spec 04, task 10.2).
Future<void> openSerendipityBottle(BuildContext context, WidgetRef ref) {
  final reduced = ref.read(motionPolicyProvider).isReduced;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: VesperColors.surface,
    barrierColor: VesperColors.scrim,
    constraints: const BoxConstraints(maxWidth: 560),
    sheetAnimationStyle: AnimationStyle(
      duration: reduced ? Duration.zero : VesperMetrics.standard,
      reverseDuration: reduced ? Duration.zero : VesperMetrics.standard,
      curve: VesperMetrics.standardCurve,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(VesperMetrics.radiusCard)),
      side: BorderSide(color: VesperColors.hairline),
    ),
    builder: (sheet) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(VesperMetrics.s5),
        child: SerendipityPairView(closeOnOpen: true),
      ),
    ),
  );
}
