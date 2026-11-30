import '../model/common.dart';
import '../scribe/char_span.dart';

/// Finds the words of a text that a search matched, the way full-text search matched them: a
/// term matches the start of a word, ignoring case and accents (spec 04, Requirement 5.1).
abstract final class Highlighter {
  static final _wordChar = RegExp(r'[\p{L}\p{N}]', unicode: true);

  static const _accents = <String, String>{
    'àáâãäåāăą': 'a',
    'çćĉċč': 'c',
    'ďđ': 'd',
    'èéêëēĕėęě': 'e',
    'ĝğġģ': 'g',
    'ĥħ': 'h',
    'ìíîïĩīĭįı': 'i',
    'ĵ': 'j',
    'ķ': 'k',
    'ĺļľŀł': 'l',
    'ñńņňŉ': 'n',
    'òóôõöøōŏő': 'o',
    'ŕŗř': 'r',
    'śŝşš': 's',
    'ţťŧ': 't',
    'ùúûüũūŭůűų': 'u',
    'ŵ': 'w',
    'ýÿŷ': 'y',
    'źżž': 'z',
  };

  static final Map<String, String> _fold = {
    for (final e in _accents.entries)
      for (final c in e.key.split('')) c: e.value,
  };

  /// Lower-cases and strips accents, one character for one character, so offsets in the folded
  /// text are offsets in the original.
  static String fold(String text) {
    final out = StringBuffer();
    for (final unit in text.split('')) {
      final lower = unit.toLowerCase();
      final single = lower.length == unit.length ? lower : unit;
      out.write(_fold[single] ?? single);
    }
    return out.toString();
  }

  static bool _isWordChar(String folded, int index) =>
      index >= 0 && index < folded.length && _wordChar.hasMatch(folded[index]);

  /// The ranges of [text] to underline: every word that starts with one of [terms], whole
  /// word included, sorted and without overlaps.
  static List<CharSpan> spans(String text, Iterable<String> terms) {
    if (text.isEmpty) return const [];
    final folded = fold(text);
    final found = <CharSpan>[];
    for (final raw in terms) {
      final term = fold(raw.trim());
      if (term.isEmpty) continue;
      var from = 0;
      while (true) {
        final at = folded.indexOf(term, from);
        if (at < 0) break;
        from = at + 1;
        if (_isWordChar(folded, at - 1)) continue; // inside a word, not at its start
        var end = at + term.length;
        while (_isWordChar(folded, end)) {
          end++;
        }
        found.add(CharSpan(at, end));
      }
    }
    if (found.isEmpty) return const [];
    found.sort((a, b) => a.start != b.start ? a.start.compareTo(b.start) : b.end.compareTo(a.end));
    final merged = <CharSpan>[found.first];
    for (final s in found.skip(1)) {
      final last = merged.last;
      if (s.start <= last.end) {
        merged[merged.length - 1] = last.union(s);
      } else {
        merged.add(s);
      }
    }
    return merged;
  }
}

/// Where a search term was said in a recording.
class TranscriptMatch {
  const TranscriptMatch({required this.index, required this.seekSec, required this.span});

  /// The transcript segment holding the match.
  final int index;

  /// Where to start playing, in seconds on the recording's own timeline: the start of the
  /// matching segment (Requirement 5.2).
  final double seekSec;

  /// The matched word, in the segment's text.
  final CharSpan span;
}

/// Maps text positions of a transcript to the segment that holds them, so a match in the
/// searchable transcript becomes a time in the recording.
abstract final class TranscriptLocator {
  /// The transcript as the search index stores it: the non-blank segments joined by a line
  /// break. Offsets into this string are what [segmentAtOffset] takes.
  static String joined(List<TranscriptSegment> segments) =>
      segments.map((s) => s.text).where((t) => t.trim().isNotEmpty).join('\n');

  /// The segment holding [offset] of [joined], or null past the end of the text. An offset on
  /// a line break belongs to the segment before it.
  static int? segmentAtOffset(List<TranscriptSegment> segments, int offset) {
    if (offset < 0) return null;
    var start = 0;
    for (var i = 0; i < segments.length; i++) {
      if (segments[i].text.trim().isEmpty) continue;
      final end = start + segments[i].text.length;
      if (offset <= end) return offset < start ? null : i;
      start = end + 1;
    }
    return null;
  }

  /// The first segment containing a word that starts with one of [terms], with the time to
  /// play from. Null when none does or the segment has no usable start time.
  static TranscriptMatch? firstMatch(List<TranscriptSegment> segments, Iterable<String> terms) {
    for (var i = 0; i < segments.length; i++) {
      final spans = Highlighter.spans(segments[i].text, terms);
      if (spans.isEmpty) continue;
      final start = segments[i].startSec;
      if (!start.isFinite) return null;
      return TranscriptMatch(index: i, seekSec: start < 0 ? 0 : start, span: spans.first);
    }
    return null;
  }
}
