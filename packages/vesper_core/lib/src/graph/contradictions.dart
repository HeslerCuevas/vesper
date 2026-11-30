import '../model/digest.dart';
import '../model/memory_card.dart';
import '../model/memory_thread.dart';

/// Checks what the Oracle says about a contradiction before it becomes a thread (spec 04,
/// task 7.1, Requirement 10.1). The model proposes; the client decides.
///
/// A contradiction is kept only when its confidence is at least [minConfidence] and BOTH quoted
/// spans really occur in the text of the card they are said to come from. Anything else is
/// dropped without a word, because a quote that is not in the memory cannot be shown to the
/// user as one.
abstract final class ContradictionValidator {
  static const minConfidence = 0.7;

  /// The shortest span worth quoting. A word or two such as "no" would match almost anywhere.
  static const minSpanLength = 4;

  /// The searchable text of a card, one string per field: what the user kept (text and
  /// transcript) and what was read from it (OCR, a link's snapshot).
  static List<String> fieldsOf(MemoryCard card) => [
    for (final r in card.rawInputs)
      if (r.text != null && r.text!.trim().isNotEmpty) r.text!,
    ?_joined(card.transcriptSegments?.map((s) => s.text)),
    if (card.ocrText != null && card.ocrText!.trim().isNotEmpty) card.ocrText!,
    for (final l in card.linkArchives ?? const <LinkArchive>[])
      if (l.snapshotText != null && l.snapshotText!.trim().isNotEmpty) l.snapshotText!,
  ];

  static String? _joined(Iterable<String>? parts) {
    if (parts == null) return null;
    final text = parts.join(' ').trim();
    return text.isEmpty ? null : text;
  }

  /// The text of [span] as it is written in [card] (its own spelling and case), or null when
  /// the span does not occur there. Whitespace runs and letter case are not compared, so a quote
  /// the model re-wrapped still matches, and the text returned is always a true substring.
  static String? locate(MemoryCard card, String span) {
    final needle = _fold(span);
    if (needle.length < minSpanLength) return null;
    for (final field in fieldsOf(card)) {
      final found = _find(field, needle);
      if (found != null) return found;
    }
    return null;
  }

  /// The quotes of [contradiction] between [source] (the newer card, which holds `newSpan`) and
  /// [target] (the earlier one, which holds `oldSpan`), or null when it must be dropped.
  static ThreadQuotes? validate({
    required MemoryCard source,
    required MemoryCard target,
    required OracleContradiction contradiction,
  }) {
    if (!contradiction.confidence.isFinite || contradiction.confidence < minConfidence) {
      return null;
    }
    if (source.id == target.id) return null;
    final newSpan = locate(source, contradiction.newSpan);
    if (newSpan == null) return null;
    final oldSpan = locate(target, contradiction.oldSpan);
    if (oldSpan == null) return null;
    return ThreadQuotes(sourceSpan: newSpan, targetSpan: oldSpan);
  }

  static String _fold(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Finds [needle] (already folded) in [field] ignoring case and whitespace runs, and returns
  /// the matching slice of the original field.
  static String? _find(String field, String needle) {
    // Map every folded character back to its place in the original text.
    final folded = StringBuffer();
    final starts = <int>[];
    final ends = <int>[];
    var i = 0;
    var pendingSpace = false;
    var spaceStart = 0;
    while (i < field.length) {
      final ch = field[i];
      if (RegExp(r'\s').hasMatch(ch)) {
        if (!pendingSpace && folded.isNotEmpty) {
          pendingSpace = true;
          spaceStart = i;
        }
        i++;
        continue;
      }
      if (pendingSpace) {
        folded.write(' ');
        starts.add(spaceStart);
        ends.add(i);
        pendingSpace = false;
      }
      final lower = ch.toLowerCase();
      for (var k = 0; k < lower.length; k++) {
        folded.write(lower[k]);
        starts.add(i);
        ends.add(i + 1);
      }
      i++;
    }
    final at = folded.toString().indexOf(needle);
    if (at < 0) return null;
    return field.substring(starts[at], ends[at + needle.length - 1]);
  }
}
