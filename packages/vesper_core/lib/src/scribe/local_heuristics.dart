import 'dart:math' as math;

import 'char_span.dart';

/// An imperative sentence the Scribe reads as a to-do ("remember to call Maya").
class TodoCandidate {
  const TodoCandidate({required this.title, required this.sourceSpan});

  /// A short, sentence-case action such as "Call Maya".
  final String title;

  /// The clause in the capture it came from.
  final CharSpan sourceSpan;

  @override
  String toString() => 'TodoCandidate($title, $sourceSpan)';
}

/// Deterministic, on-device structure for a capture (Requirement 8.3): a fallback
/// headline, keyword tags and imperative to-dos. It is what a card shows while it is
/// still "Divining..." and what it keeps when the backend is unreachable.
abstract final class LocalHeuristics {
  static const headlineWords = 7;
  static const maxTags = 5;
  static const maxTodoWords = 12;

  // ---------------------------------------------------------------- headline

  /// The first sentence of [text], trimmed to [headlineWords] words. A capture that is
  /// only a link gets its host. Empty text gives an empty headline.
  static String fallbackHeadline(String text) {
    final cleaned = _stripLinks(text);
    for (final raw in cleaned.split(_lineBreakRe)) {
      final line = raw.replaceFirst(_markdownLeadRe, '').trim();
      if (line.isEmpty) continue;
      final sentence = _firstSentence(line);
      final words = sentence.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      if (words.isEmpty) continue;
      final head = words.take(headlineWords).join(' ');
      final trimmed = head.replaceFirst(_trailingPunctuationRe, '');
      if (trimmed.isNotEmpty) return trimmed;
    }
    final host = _firstHost(text);
    return host ?? '';
  }

  static String _firstSentence(String line) {
    final m = _sentenceEndRe.firstMatch(line);
    return m == null ? line : line.substring(0, m.start + 1);
  }

  static String _stripLinks(String text) => text.replaceAll(_linkRe, ' ');

  static String? _firstHost(String text) {
    final m = _linkRe.firstMatch(text);
    if (m == null) return null;
    final raw = m.group(0)!.replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
    final host = raw.split(RegExp(r'[/?#:]')).first.replaceFirst(RegExp(r'^www\.'), '');
    return host.isEmpty ? null : host;
  }

  // -------------------------------------------------------------------- tags

  /// Up to [max] keywords, best first. Score is term frequency times inverse document
  /// frequency. Without a corpus every word has the same IDF, and a small preference for
  /// longer (rarer) words breaks ties, then the first mention wins.
  ///
  /// Pass [documentFrequency] (word to number of cards containing it) and
  /// [documentCount] to weight against the user's own vault.
  static List<String> keywords(
    String text, {
    int max = maxTags,
    Map<String, int>? documentFrequency,
    int documentCount = 0,
  }) {
    final counts = <String, int>{};
    final firstSeen = <String, int>{};
    var position = 0;
    for (final m in _wordRe.allMatches(_stripLinks(text))) {
      final word = m.group(0)!.toLowerCase().replaceAll(RegExp(r"['\u2019]s$"), '');
      if (word.length < 3 || _stopwords.contains(word) || _numberRe.hasMatch(word)) continue;
      counts[word] = (counts[word] ?? 0) + 1;
      firstSeen.putIfAbsent(word, () => position++);
    }
    if (counts.isEmpty) return const [];

    double score(String w) {
      final tf = counts[w]!.toDouble();
      final idf = documentFrequency == null || documentCount <= 0
          ? 1.0
          : math.log((documentCount + 1) / ((documentFrequency[w] ?? 0) + 1)) + 1;
      final rarity = 1 + (w.length > 10 ? 10 : w.length) / 40;
      return tf * idf * rarity;
    }

    final words = counts.keys.toList()
      ..sort((a, b) {
        final byScore = score(b).compareTo(score(a));
        return byScore != 0 ? byScore : firstSeen[a]!.compareTo(firstSeen[b]!);
      });
    return words.take(max).toList();
  }

  // ------------------------------------------------------------------- to-dos

  /// Imperative to-dos: "remember to...", "need to...", "don't forget to...", "todo:",
  /// checkboxes, and sentences that open with an everyday action verb ("buy oat milk").
  static List<TodoCandidate> todos(String text) {
    final out = <TodoCandidate>[];
    final seen = <String>{};
    for (final clause in _clauses(text)) {
      final title = _todoTitle(clause.text);
      if (title == null) continue;
      if (seen.add(title.toLowerCase())) {
        out.add(TodoCandidate(title: title, sourceSpan: clause.span));
      }
    }
    return out;
  }

  static Iterable<({String text, CharSpan span})> _clauses(String text) sync* {
    var start = 0;
    for (final m in _clauseBreakRe.allMatches(text)) {
      final end = text[m.start] == '\n' ? m.start : m.start + 1;
      final piece = text.substring(start, end);
      if (piece.trim().isNotEmpty) yield (text: piece, span: CharSpan(start, start + piece.length));
      start = m.end;
    }
    final tail = text.substring(start);
    if (tail.trim().isNotEmpty) yield (text: tail, span: CharSpan(start, text.length));
  }

  static String? _todoTitle(String clause) {
    var s = clause.trim();
    if (s.isEmpty || s.endsWith('?')) return null;
    final checkbox = _checkboxRe.hasMatch(s);
    s = s.replaceFirst(_bulletRe, '').trim();

    String? body;
    final lead = _todoLeadRe.firstMatch(s);
    if (lead != null) {
      body = lead.group(1);
    } else if (checkbox) {
      body = s;
    } else if (_startsWithAction(s)) {
      body = s;
    }
    if (body == null) return null;

    body = body.replaceFirst(_trailingPunctuationRe, '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final words = body.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty || (!checkbox && lead == null && words.length < 2)) return null;
    final title = words.take(maxTodoWords).join(' ');
    return title[0].toUpperCase() + title.substring(1);
  }

  static bool _startsWithAction(String s) {
    final m = _wordRe.firstMatch(s);
    if (m == null || m.start != 0) return false;
    final first = m.group(0)!.toLowerCase();
    if (first == 'pick') return RegExp(r'^pick\s+up\b', caseSensitive: false).hasMatch(s);
    return _actionVerbs.contains(first);
  }

  // ---------------------------------------------------------------- patterns

  static const _verbs =
      'buy|call|email|text|send|book|schedule|pay|finish|renew|submit|order|check|fix|clean|'
      'return|cancel|reply|write|update|ask|bring|get|print|sign|register|apply|prepare|'
      'plan|review|pack|water|feed|clear|wash|cook|charge|download|install|back up|backup|'
      'transfer|confirm|follow up|invite|thank|visit';

  static final _actionVerbs = <String>{
    for (final v in _verbs.split('|'))
      if (!v.contains(' ')) v,
  };

  static final _todoLeadRe = RegExp(
    r'^(?:(?:please|also|and|then|just|oh|ok)\s+)*'
    r'(?:(?:i\s+)?(?:(?:really\s+)?(?:need|have|got|want|ought|must|should|gotta)(?:\s+to|\s+got\s+to)?|'
    r"remember\s+to)|don['\u2019]?t\s+forget(?:\s+to)?|make\s+sure(?:\s+to)?|remind\s+me\s+to|"
    r'to-?do:?|todo:?|task:?)\s+(.+)$',
    caseSensitive: false,
    dotAll: true,
  );

  static final _linkRe = RegExp(
    r'''\bhttps?://[^\s<>"'`]+|\bwww\.[^\s<>"'`]+''',
    caseSensitive: false,
  );

  static final _wordRe = RegExp(r"[\p{L}][\p{L}\p{N}'\u2019\-]*", unicode: true);
  static final _numberRe = RegExp(r'^\d');
  static final _lineBreakRe = RegExp(r'\r?\n');
  static final _markdownLeadRe = RegExp(r'^\s*(?:#{1,6}\s+|[-*+>]\s+|\d+[.)]\s+|\[[ xX]\]\s*)+');
  static final _sentenceEndRe = RegExp(r'[.!?](?=\s|$)');
  static final _trailingPunctuationRe = RegExp(r'[\s.,;:!?\p{Pd}]+$', unicode: true);
  static final _clauseBreakRe = RegExp(r'[.!?;](?=\s|$)\s*|\n+');
  static final _bulletRe = RegExp(r'^\s*(?:[-*+]\s+|\d+[.)]\s+)?(?:\[[ xX]\]\s*)?');
  static final _checkboxRe = RegExp(r'^\s*(?:[-*+]\s+)?\[[ xX]\]');

  static const _stopwords = <String>{
    'a', 'about', 'above', 'after', 'again', 'against', 'all', 'also', 'am', 'an', 'and', 'any',
    'are', "aren't", 'as', 'at', 'be', 'because', 'been', 'before', 'being', 'below', 'between',
    'both', 'but', 'by', 'can', "can't", 'cannot', 'could', "couldn't", 'did', "didn't", 'do',
    'does', "doesn't", 'doing', "don't", 'down', 'during', 'each', 'few', 'for', 'from',
    'further', 'had', "hadn't", 'has', "hasn't", 'have', "haven't", 'having', 'he', "he'd",
    "he'll", "he's", 'her', 'here', "here's", 'hers', 'herself', 'him', 'himself', 'his', 'how',
    "how's", 'i', "i'd", "i'll", "i'm", "i've", 'if', 'in', 'into', 'is', "isn't", 'it', "it's",
    'its', 'itself', "let's", 'me', 'more', 'most', "mustn't", 'my', 'myself', 'no', 'nor', 'not',
    'of', 'off', 'on', 'once', 'only', 'or', 'other', 'ought', 'our', 'ours', 'ourselves', 'out',
    'over', 'own', 'same', "shan't", 'she', "she'd", "she'll", "she's", 'should', "shouldn't",
    'so', 'some', 'such', 'than', 'that', "that's", 'the', 'their', 'theirs', 'them',
    'themselves', 'then', 'there', "there's", 'these', 'they', "they'd", "they'll", "they're",
    "they've", 'this', 'those', 'through', 'to', 'too', 'under', 'until', 'up', 'very', 'was',
    "wasn't", 'we', "we'd", "we'll", "we're", "we've", 'were', "weren't", 'what', "what's",
    'when', "when's", 'where', "where's", 'which', 'while', 'who', "who's", 'whom', 'why',
    "why's", 'will', 'with', "won't", 'would', "wouldn't", 'you', "you'd", "you'll", "you're",
    "you've", 'your', 'yours', 'yourself', 'yourselves',
    // Everyday filler that never makes a good tag.
    'just', 'like', 'really', 'got', 'get', 'gets', 'going', 'gonna', 'need', 'needs', 'want',
    'wants', 'make', 'makes', 'thing', 'things', 'stuff', 'lot', 'one', 'two', 'maybe', 'still',
    'okay', 'yeah', 'well', 'think', 'know', 'see', 'say', 'said', 'let', 'now', 'today',
    'tomorrow', 'tonight', 'yesterday', 'remember', 'forget', 'todo', 'note', 'notes', 'http',
    'https', 'www', 'com', 'org', 'net', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday',
    'saturday', 'sunday', 'january', 'february', 'march', 'april', 'june', 'july', 'august',
    'september', 'october', 'november', 'december',
  };
}
