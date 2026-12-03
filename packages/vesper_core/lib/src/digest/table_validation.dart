import '../model/common.dart' show StructuredTable;

/// What an unknown table cell reads as. The crew is told never to invent a value, and the
/// client fills any gap with this instead of leaving a hole (Requirement 6.2).
const String unknownTableCell = '-';

/// Validates a Voice-to-Structured-Table before it is stored or drawn (spec 02 task 8.3).
///
/// The model is an untrusted source of shapes, so a table is kept only when it can be
/// drawn as a grid:
///
/// - at least 2 columns and at least 2 rows;
/// - every header is non-blank;
/// - no row is longer than the header row; a shorter row is padded with [unknownTableCell];
/// - a blank cell reads as [unknownTableCell]; other cells are trimmed.
///
/// Returns the normalized table, or null when the shape is unusable (the card then simply
/// has no table; its transcript and audio stay).
abstract final class TableValidator {
  static StructuredTable? validate(StructuredTable? table) {
    if (table == null) return null;
    final headers = [for (final h in table.headers) h.trim()];
    if (headers.length < 2 || headers.any((h) => h.isEmpty)) return null;

    final rows = <List<String>>[];
    for (final row in table.rows) {
      if (row.length > headers.length) return null;
      rows.add([
        for (var i = 0; i < headers.length; i++)
          i < row.length && row[i].trim().isNotEmpty ? _clean(row[i]) : unknownTableCell,
      ]);
    }
    if (rows.length < 2) return null;
    return StructuredTable(headers: headers, rows: rows);
  }

  /// A cell trimmed, and any cell that is only a dash (a hyphen, an en dash, an em dash) read as
  /// [unknownTableCell]: the crew may still write a long dash for a value nobody said.
  static String _clean(String cell) {
    final trimmed = cell.trim();
    return _onlyDashes.hasMatch(trimmed) ? unknownTableCell : trimmed;
  }

  static final _onlyDashes = RegExp(r'^\p{Pd}+$', unicode: true);

  /// Whether [table] already satisfies every rule above, without changing it.
  static bool isValid(StructuredTable table) => validate(table) == table;
}
