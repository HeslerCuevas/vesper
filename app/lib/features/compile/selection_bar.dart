import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'compile_sheet.dart';
import 'selection_controller.dart';

/// The action bar at the bottom of the screen while two or more memories are picked (spec 04,
/// task 11.1, Requirement 9.2): how many, Compile as an Outline, a Checklist or an Executive
/// Summary, and Clear. It floats above the capture surface and the bottom bar, and is not there
/// at all with fewer than two.
class SelectionBar extends ConsumerWidget {
  const SelectionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(selectionProvider.select((s) => s.length));
    if (count < minCompileCards) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final compact = Breakpoint.of(context).isCompact;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        // Above the docked capture surface, and on phones the bottom bar too.
        padding: EdgeInsets.fromLTRB(VesperMetrics.s4, 0, VesperMetrics.s4, compact ? 180 : 116),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: VesperColors.elevated,
              borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
              border: Border.all(color: VesperColors.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(VesperMetrics.s3),
              child: Semantics(
                container: true,
                liveRegion: true,
                label: '$count memories selected',
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: VesperMetrics.s2,
                  runSpacing: VesperMetrics.s2,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s2),
                      child: Text('$count selected', style: type.label),
                    ),
                    for (final mode in CompileMode.values)
                      QuietButton(
                        label: mode.label,
                        onPressed: () => startCompile(context, ref, mode),
                      ),
                    QuietButton(
                      label: 'Clear',
                      icon: VesperIcons.close,
                      onPressed: ref.read(selectionProvider.notifier).clear,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
