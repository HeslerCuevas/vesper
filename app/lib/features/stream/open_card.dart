import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/providers.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import 'memory_detail.dart';

/// Opens a memory the way the current layout reads it: a full-screen route on phones,
/// a bottom sheet on tablets, the right-hand drawer on desktop. Opening a card counts
/// as an interaction, which resets its decay (Requirement 7.7).
void openCard(BuildContext context, WidgetRef ref, String id) {
  ref.read(cardRepositoryProvider).touch(id);
  switch (Breakpoint.of(context)) {
    case Breakpoint.compact:
      context.push('/card/$id');
    case Breakpoint.medium:
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: VesperColors.surface,
        barrierColor: VesperColors.scrim,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(VesperMetrics.radiusCard)),
          side: BorderSide(color: VesperColors.hairline),
        ),
        builder: (sheet) => SizedBox(
          height: MediaQuery.sizeOf(sheet).height * 0.78,
          child: MemoryDetail(cardId: id),
        ),
      );
    case Breakpoint.expanded:
    case Breakpoint.large:
      ref.read(selectedCardIdProvider.notifier).select(id);
  }
}
