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

  /// The room the one-row bar needs (count, three buttons and Clear). With less, the count and
  /// Clear sit over three equal buttons, so nothing ever wraps or runs off the bar.
  static const double singleRowWidth = 640;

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
          constraints: const BoxConstraints(maxWidth: 720),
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
                // Never wraps: one row where it fits, and on a phone a count line over three
                // equal buttons, so the bar is the same shape at every count and width.
                child: LayoutBuilder(
                  builder: (context, box) => box.maxWidth < singleRowWidth
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: VesperMetrics.s1),
                                    child: Text('$count selected', style: type.label),
                                  ),
                                ),
                                _clear(ref),
                              ],
                            ),
                            const SizedBox(height: VesperMetrics.s2),
                            Row(
                              children: [
                                for (final (i, mode) in CompileMode.values.indexed) ...[
                                  if (i > 0) const SizedBox(width: VesperMetrics.s2),
                                  Expanded(child: _mode(context, ref, mode, short: true)),
                                ],
                              ],
                            ),
                          ],
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s2),
                              child: Text('$count selected', style: type.label),
                            ),
                            for (final mode in CompileMode.values) ...[
                              const SizedBox(width: VesperMetrics.s2),
                              _mode(context, ref, mode),
                            ],
                            const SizedBox(width: VesperMetrics.s2),
                            _clear(ref),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A compile button. On a phone the long name is shortened to fit three across, and the
  /// full name stays its accessible name.
  Widget _mode(BuildContext context, WidgetRef ref, CompileMode mode, {bool short = false}) =>
      QuietButton(
        label: short && mode == CompileMode.summary ? 'Summary' : mode.label,
        semanticLabel: mode.label,
        expand: short,
        onPressed: () => startCompile(context, ref, mode),
      );

  Widget _clear(WidgetRef ref) => QuietButton(
    label: 'Clear',
    icon: VesperIcons.close,
    onPressed: ref.read(selectionProvider.notifier).clear,
  );
}
