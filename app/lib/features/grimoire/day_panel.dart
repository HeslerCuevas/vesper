import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'grimoire_providers.dart';
import 'task_row.dart';

/// Everything on the selected day, each entry beside the memory it came from: a thumbnail
/// (or the glyph of its kind) and its headline, one tap from the inspection view
/// (spec 05, Requirement 2.2). Each entry carries the one-tap overrides.
class DayPanel extends ConsumerWidget {
  const DayPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final l10n = MaterialLocalizations.of(context);
    final day = ref.watch(selectedDayProvider);
    final entries = ref.watch(calendarEntriesProvider)[day] ?? const <CalendarEntry>[];
    final dense = Breakpoint.of(context).hasSidebar;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(l10n.formatFullDate(day), style: type.cardTitle)),
        const SizedBox(height: VesperMetrics.s1),
        Text(
          entries.isEmpty
              ? 'Nothing planned for this day.'
              : '${entries.length} ${entries.length == 1 ? 'thing' : 'things'} on this day',
          style: type.body,
        ),
        const SizedBox(height: VesperMetrics.s2),
        for (final (i, entry) in entries.indexed) ...[
          if (i > 0) const _Rule(),
          entry.isStep
              ? StepRow(key: ValueKey(entry.key), entry: entry)
              : TaskRow(key: ValueKey(entry.key), item: entry.item, thumbnail: true, dense: dense),
        ],
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: VesperColors.hairline);
}
