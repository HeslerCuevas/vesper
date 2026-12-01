import '../model/memory_card.dart';
import 'synthesis.dart';

/// The kinds of document Compile writes (spec 04, Requirement 9.2).
enum CompileMode {
  outline('Outline'),
  checklist('Checklist'),
  summary('Executive Summary');

  const CompileMode(this.label);

  /// The name on the button.
  final String label;

  /// The value of `mode` on the wire.
  String get wire => name;
}

/// How many cards one Compile takes, at least and at most.
const minCompileCards = 2;
const maxCompileCards = 20;

/// The body of `POST /v1/compile`: the mode and the selected cards, numbered 1 to 20.
class CompileRequest {
  const CompileRequest({
    required this.mode,
    required this.now,
    required this.timezone,
    required this.cards,
    this.utcOffset = Duration.zero,
  });

  final CompileMode mode;
  final DateTime now;
  final String timezone;
  final Duration utcOffset;
  final List<SynthesisCardInput> cards;

  /// The refs the server was told about: the only ones the document may cite.
  Set<int> get refs => {for (final c in cards) c.ref};

  /// The card id behind [ref], or null.
  String? idOf(int ref) {
    for (final c in cards) {
      if (c.ref == ref) return c.id;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'mode': mode.wire,
    'now': SynthesisRequest.isoWithOffset(now, utcOffset),
    'timezone': timezone,
    'cards': [for (final c in cards) c.toJson()],
  };

  /// Numbers the first [maxCompileCards] of [selected] 1, 2, 3 and so on, in the order given.
  ///
  /// Each card gives its title, its summary (or the start of its text) and up to three short
  /// snippets of what it holds, cut to the limits of the endpoint.
  static CompileRequest build({
    required CompileMode mode,
    required DateTime now,
    required String timezone,
    Duration utcOffset = Duration.zero,
    required List<MemoryCard> selected,
    required String Function(MemoryCard card) titleOf,
  }) {
    String cut(String s, int max) => s.length <= max ? s : s.substring(0, max).trimRight();
    final cards = <SynthesisCardInput>[];
    for (final card in selected) {
      if (cards.length == maxCompileCards) break;
      final summary = card.summary?.trim();
      cards.add(
        SynthesisCardInput(
          ref: cards.length + 1,
          id: card.id,
          headline: cut(titleOf(card), 200),
          summary: summary == null || summary.isEmpty ? null : cut(summary, 1000),
          snippets: [
            for (final s in snippetsOf(card))
              if (s.trim().isNotEmpty) cut(s.trim(), 400),
          ].take(3).toList(),
          createdAt: card.createdAt,
        ),
      );
    }
    return CompileRequest(
      mode: mode,
      now: now,
      timezone: timezone,
      utcOffset: utcOffset,
      cards: cards,
    );
  }

  /// What a card holds besides its summary: what the user wrote, what was said, the text read
  /// from a picture, the bullets of a saved page. Short pieces, most telling first.
  static List<String> snippetsOf(MemoryCard card) => [
    for (final r in card.rawInputs)
      if (r.text != null && r.text!.trim().isNotEmpty) r.text!.trim(),
    if (card.transcriptSegments != null && card.transcriptSegments!.isNotEmpty)
      card.transcriptSegments!.map((s) => s.text.trim()).join(' '),
    if (card.ocrText != null && card.ocrText!.trim().isNotEmpty) card.ocrText!.trim(),
    for (final link in card.linkArchives ?? const <LinkArchive>[])
      if (link.bullets.isNotEmpty) link.bullets.join('. '),
  ];
}

/// Checks the document a model wrote before anything is shown (spec 04, task 11.3, Requirement
/// 9.3). The model is not trusted: it can cite a card that was never sent, cite nothing, or return
/// the wrong shape. Whatever it returns, the result only ever cites refs of the request.
abstract final class CompiledDocument {
  /// The longest document the endpoint returns.
  static const maxChars = 8000;

  // A citation is a bracketed list of numbers: [3] or [1, 2]. "- [ ]" and "- [x]" are not.
  static final _citation = RegExp(r'\[\s*\d+(?:\s*[,;]\s*\d+)*\s*\]');
  static final _digits = RegExp(r'\d+');

  /// Every ref [markdown] cites, valid or not, in order of appearance, without repeats.
  static List<int> citedRefs(String markdown) {
    final out = <int>[];
    for (final m in _citation.allMatches(markdown)) {
      for (final d in _digits.allMatches(m.group(0)!)) {
        final n = int.parse(d.group(0)!);
        if (!out.contains(n)) out.add(n);
      }
    }
    return out;
  }

  /// [markdown] with only the citations to [sentRefs] left: `[1, 9]` becomes `[1]`, a marker with
  /// none left is removed together with the space before it. Whitespace is tidied. Null when
  /// nothing is left to show or no valid citation remains. Never throws.
  static String? validate(Object? raw, {required Set<int> sentRefs}) {
    final markdown = switch (raw) {
      final Map<dynamic, dynamic> m when m['markdown'] is String => m['markdown']! as String,
      final String s => s,
      _ => null,
    };
    if (markdown == null) return null;
    var text = markdown.replaceAll('\r\n', '\n').trim();
    if (text.isEmpty || text.length > maxChars) return null;
    text = text.replaceAllMapped(_citation, (m) {
      final kept = <int>[];
      for (final d in _digits.allMatches(m.group(0)!)) {
        final n = int.parse(d.group(0)!);
        if (sentRefs.contains(n) && !kept.contains(n)) kept.add(n);
      }
      return kept.map((n) => '[$n]').join();
    });
    text = text
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        // Double spaces inside a line, never the indent that nests a bullet.
        .replaceAllMapped(RegExp(r'(?<=\S)[ \t]{2,}'), (_) => ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    if (text.isEmpty) return null;
    if (!citedRefs(text).any(sentRefs.contains)) return null;
    return text;
  }
}
