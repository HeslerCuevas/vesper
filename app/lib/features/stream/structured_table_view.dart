import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// A voice-to-table comparison, drawn as a quiet grid (spec 02 task 8.3, Requirement 6).
///
/// Hairline rules between rows, serif-free Inter text, no fills and no column badges. An
/// unknown cell reads as the em dash the validator put there, in the muted color, so a
/// gap looks like a gap and never like a value. A table wider than the drawer scrolls
/// sideways instead of squeezing its columns.
class StructuredTableView extends StatelessWidget {
  const StructuredTableView({required this.table, super.key});

  final StructuredTable table;

  /// Columns share the width while each stays at least this wide.
  static const minColumnWidth = 84.0;

  /// Column width once the table is too wide to fit and scrolls sideways.
  static const scrollColumnWidth = 132.0;

  static final _dashOnly = RegExp(r'^\p{Pd}+$', unicode: true);
  static bool isUnknown(String cell) => _dashOnly.hasMatch(cell.trim());

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final rule = BorderSide(color: VesperColors.hairline);
    final columns = table.headers.length;

    Widget grid(TableColumnWidth width) => Table(
      defaultColumnWidth: width,
      border: TableBorder(top: rule, bottom: rule, horizontalInside: rule),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        TableRow(
          children: [
            for (final header in table.headers)
              _Cell(
                text: header,
                style: type.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        for (final row in table.rows)
          TableRow(
            children: [
              for (final cell in row)
                _Cell(
                  text: cell,
                  style: isUnknown(cell)
                      ? type.body.copyWith(color: VesperColors.textSecondary)
                      : type.body,
                ),
            ],
          ),
      ],
    );

    return Semantics(
      container: true,
      label: 'Comparison table, ${table.rows.length} rows by $columns columns',
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Columns share the width and their text wraps when they all fit. Only a table
          // too wide for that scrolls sideways, with columns wide enough to read.
          final fits = columns * minColumnWidth <= constraints.maxWidth;
          if (fits) return grid(const FlexColumnWidth());
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: grid(const FixedColumnWidth(scrollColumnWidth)),
          );
        },
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, VesperMetrics.s2, VesperMetrics.s3, VesperMetrics.s2),
    child: Text(text, style: style),
  );
}
