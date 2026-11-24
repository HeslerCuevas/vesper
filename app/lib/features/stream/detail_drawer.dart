import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'memory_detail.dart';

/// The 340 dp detail pane on expanded and large layouts: the selected memory, or a
/// quiet line while none is open.
class DetailDrawer extends ConsumerWidget {
  const DetailDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final selected = ref.watch(selectedCardIdProvider);
    return Container(
      width: VesperMetrics.drawerWidth,
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: VesperColors.hairline)),
      ),
      child: selected == null
          ? Padding(
              padding: const EdgeInsets.all(VesperMetrics.drawerPadding),
              child: Text('Choose a memory to read it here.', style: type.body),
            )
          : MemoryDetail(cardId: selected),
    );
  }
}
