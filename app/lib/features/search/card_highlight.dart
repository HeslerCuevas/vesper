import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:vesper_core/vesper_core.dart';

import '../../data/search/lexical_search.dart';
import 'search_controller.dart';

/// What a result card shows about why it matched (spec 04, tasks 3.1 and 3.2).
@immutable
class CardHighlight {
  const CardHighlight({required this.terms, this.field, this.snippet, this.seekSec});

  /// The words that were searched for. Underlined wherever the card shows them.
  final List<String> terms;

  /// The field the snippet comes from: the transcript, OCR, a link snapshot or the text.
  final MatchField? field;

  /// A window of text around the match, with the matched words marked.
  final MarkedText? snippet;

  /// Where in the recording the match was said, when it was in a transcript.
  final double? seekSec;

  /// The snippet replaces the card's excerpt when the match is in a field the card does not
  /// show (transcript, OCR, snapshot), or deep in a long text.
  bool get hasSnippet => snippet != null && snippet!.text.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is CardHighlight &&
      listEquals(other.terms, terms) &&
      other.field == field &&
      other.snippet?.text == snippet?.text &&
      other.seekSec == seekSec;

  @override
  int get hashCode => Object.hash(Object.hashAll(terms), field, snippet?.text, seekSec);

  /// Builds the highlight of [result] for [card], or null when the search has no words to
  /// show (a filter-only search).
  static CardHighlight? of(SearchResult result, QueryPlan plan, MemoryCard card) {
    if (plan.terms.isEmpty) return null;
    final hit = result.lexical;
    final field = hit?.field;
    final snippet = hit != null && hit.snippet.hasMatch ? hit.snippet : null;
    double? seek;
    if (field == MatchField.transcript) {
      seek = TranscriptLocator.firstMatch(
        card.transcriptSegments ?? const <TranscriptSegment>[],
        plan.terms,
      )?.seekSec;
    }
    return CardHighlight(terms: plan.terms, field: field, snippet: snippet, seekSec: seek);
  }
}
