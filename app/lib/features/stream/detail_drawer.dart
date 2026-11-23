import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// The 340 dp detail pane on expanded and large layouts.
///
/// Task 6 ships the quiet empty state; task 7 fills it with the selected memory.
class DetailDrawer extends StatelessWidget {
  const DetailDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Container(
      width: VesperMetrics.drawerWidth,
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: VesperColors.hairline)),
      ),
      padding: const EdgeInsets.all(VesperMetrics.drawerPadding),
      child: Text('Choose a memory to read it here.', style: type.body),
    );
  }
}
