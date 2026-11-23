import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// The 28 dp terracotta circle with a feather, and the serif wordmark.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key});

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Semantics(
      label: 'Vesper',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandMark(),
          const SizedBox(width: VesperMetrics.s3 - 2),
          Text('Vesper', style: type.wordmark),
        ],
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: VesperMetrics.brandMark,
    height: VesperMetrics.brandMark,
    decoration: const BoxDecoration(color: VesperColors.accent, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: const Icon(VesperIcons.brand, size: 15, color: VesperColors.textPrimary),
  );
}
