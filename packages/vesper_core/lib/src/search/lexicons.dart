import '../model/common.dart';

/// Mood phrases people use for the ten-word vibe vocabulary (Requirement 3.1).
abstract final class MoodSynonyms {
  /// The vibe a lower-case word stands for, or null.
  static Vibe? vibeFor(String word) => _byWord[word];

  static const _groups = <Vibe, List<String>>{
    Vibe.inspired: ['inspired', 'inspiring', 'inspiration', 'inspire', 'inspires'],
    Vibe.stressed: [
      'stressed',
      'stressful',
      'stress',
      'stressing',
      'overwhelmed',
      'anxious',
      'anxiety',
      'rant',
      'rants',
      'ranting',
      'ranted',
    ],
    Vibe.excited: ['excited', 'exciting', 'excitement', 'thrilled'],
    Vibe.skeptical: ['skeptical', 'sceptical', 'skeptic', 'doubtful', 'doubts'],
    Vibe.funny: [
      'funny',
      'lol',
      'hilarious',
      'humor',
      'humour',
      'joke',
      'jokes',
      'laugh',
      'laughing',
      'amusing',
    ],
    Vibe.urgent: ['urgent', 'urgently', 'asap'],
    Vibe.reflective: ['reflective', 'reflecting', 'reflection', 'thoughtful'],
    Vibe.calm: ['calm', 'calming', 'peaceful', 'relaxing', 'relaxed', 'serene'],
    Vibe.curious: ['curious', 'curiosity', 'wondering', 'intrigued'],
    Vibe.frustrated: ['frustrated', 'frustrating', 'frustration', 'annoyed', 'annoying', 'angry'],
  };

  static final Map<String, Vibe> _byWord = {
    for (final e in _groups.entries)
      for (final w in e.value) w: e.key,
  };
}

/// One layout word a query may use, and the layout tags it stands for (Requirement 4.1).
class LayoutPhrase {
  const LayoutPhrase(this.pattern, this.tags, this.label);

  final String pattern;
  final List<String> tags;

  /// The chip text.
  final String label;
}

abstract final class LayoutLexicon {
  static final List<(RegExp, LayoutPhrase)> phrases = [
    for (final p in _phrases) (RegExp('\\b(?:${p.pattern})\\b'), p),
  ];

  static const _phrases = <LayoutPhrase>[
    LayoutPhrase('boarding passe?s?', ['boarding pass'], 'boarding pass'),
    LayoutPhrase('receipts?|invoices?', ['receipt'], 'receipt'),
    LayoutPhrase('tickets?', ['ticket'], 'ticket'),
    LayoutPhrase('barcodes?|qr codes?', ['barcode'], 'barcode'),
    LayoutPhrase('maps?', ['map'], 'map'),
    LayoutPhrase('(?:pricing|price|comparison) tables?|pricing page', [
      'pricing table',
      'table',
    ], 'pricing table'),
    LayoutPhrase('charts?|graphs?', ['chart', 'graph'], 'chart'),
    LayoutPhrase('menus?', ['menu'], 'menu'),
    LayoutPhrase('flyers?|posters?', ['flyer', 'poster'], 'flyer'),
    LayoutPhrase('mock-?ups?|wireframes?', ['mockup', 'wireframe'], 'mockup'),
    LayoutPhrase('on the right', ['right'], 'on the right'),
    LayoutPhrase('on the left', ['left'], 'on the left'),
  ];
}

/// Words that carry no search meaning once the filter phrases are gone.
const searchFillerWords = <String>{
  'a',
  'about',
  'again',
  'all',
  'also',
  'am',
  'an',
  'and',
  'any',
  'are',
  'as',
  'at',
  'be',
  'been',
  'but',
  'by',
  'can',
  'could',
  'did',
  'do',
  'does',
  'every',
  'find',
  'for',
  'from',
  'get',
  'give',
  'had',
  'has',
  'have',
  'how',
  'i',
  'if',
  'in',
  'into',
  'is',
  'it',
  'its',
  'just',
  'kept',
  'list',
  'made',
  'me',
  'memories',
  'memory',
  'mention',
  'mentioned',
  'mentioning',
  'mentions',
  'mine',
  'my',
  'note',
  'notes',
  'of',
  'on',
  'one',
  'ones',
  'or',
  'our',
  'out',
  'over',
  'related',
  'saved',
  'should',
  'show',
  'so',
  'some',
  'stuff',
  'take',
  'taken',
  'than',
  'that',
  'the',
  'then',
  'there',
  'these',
  'thing',
  'things',
  'this',
  'those',
  'to',
  'took',
  'up',
  'was',
  'we',
  'were',
  'what',
  'when',
  'where',
  'which',
  'while',
  'who',
  'whom',
  'whose',
  'why',
  'will',
  'with',
  'would',
  'wrote',
  'you',
  'your',
};
