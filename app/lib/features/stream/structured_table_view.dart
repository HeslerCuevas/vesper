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

  /// A column never grows wider than this; longer text wraps.
  static const maxColumnWidth = 180.0;

  /// A column never shrinks below this, so a short header is still easy to hit and read.
  static const minColumnWidth = 72.0;

  static bool isUnknown(String cell) => cell == unknownTableCell;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final rule = BorderSide(color: VesperColors.hairline);
    return Semantics(
      container: true,
      label: 'Comparison table, ${table.rows.length} rows by ${table.headers.length} columns',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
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
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      minWidth: StructuredTableView.minColumnWidth,
      maxWidth: StructuredTableView.maxColumnWidth,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(0, VesperMetrics.s2, VesperMetrics.s4, VesperMetrics.s2),
      child: Text(text, style: style),
    ),
  );
}
