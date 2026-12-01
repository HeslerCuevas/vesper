import '../model/memory_card.dart';

/// How many cards one question may cite, and how many bullets an answer may have
/// (spec 04, Requirement 6).
const maxSynthesisCards = 12;
const maxAnswerBullets = 6;

/// One card as it is sent to `POST /v1/synthesize`. [ref] is the number the answer cites it by.
class SynthesisCardInput {
  const SynthesisCardInput({
    required this.ref,
    required this.id,
    required this.headline,
    required this.createdAt,
    this.summary,
    this.snippets = const [],
  });

  final int ref;
  final String id;
  final String headline;
  final String? summary;
  final List<String> snippets;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'ref': ref,
    'id': id,
    'headline': headline,
    'summary': ?summary,
    'snippets': snippets,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}

/// The body of `POST /v1/synthesize`: the question and the top results, numbered 1 to 12.
class SynthesisRequest {
  const SynthesisRequest({
    required this.question,
    required this.now,
    required this.timezone,
    required this.cards,
    this.utcOffset = Duration.zero,
  });

  final String question;
  final DateTime now;
  final String timezone;

  /// The user's offset from UTC, so `now` reads as the wall clock they live by ("last Tuesday"
  /// and "this morning" depend on it).
  final Duration utcOffset;
  final List<SynthesisCardInput> cards;

  /// The refs the server was told about: the only ones an answer may cite.
  Set<int> get refs => {for (final c in cards) c.ref};

  /// The card id behind [ref], or null.
  String? idOf(int ref) {
    for (final c in cards) {
      if (c.ref == ref) return c.id;
    }
    return null;
  }

  /// 2026-11-30T09:15:00-04:00: the local wall clock of [instant] under [offset], with the offset.
  static String isoWithOffset(DateTime instant, Duration offset) {
    if (offset == Duration.zero) return instant.toUtc().toIso8601String();
    final local = instant.toUtc().add(offset);
    String two(int v) => v.toString().padLeft(2, '0');
    final minutes = offset.inMinutes.abs();
    final sign = offset.isNegative ? '-' : '+';
    return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}T'
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}'
        '$sign${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }

  /// A readable zone for the model: UTC-04:00.
  static String zoneName(Duration offset) {
    final minutes = offset.inMinutes.abs();
    final sign = offset.isNegative ? '-' : '+';
    return 'UTC$sign${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
  }

  Map<String, Object?> toJson() => {
    'question': question,
    'now': isoWithOffset(now, utcOffset),
    'timezone': timezone,
    'cards': [for (final c in cards) c.toJson()],
  };

  /// Numbers the best [maxSynthesisCards] of [results] 1, 2, 3 and so on in rank order.
  ///
  /// Each card gives its title, its summary (or the start of its text) and up to three short
  /// snippets, cut to the limits of the endpoint. [snippetsOf] supplies the snippets: the
  /// words around the match in the transcript, the OCR text or the link snapshot.
  static SynthesisRequest build({
    required String question,
    required DateTime now,
    required String timezone,
    Duration utcOffset = Duration.zero,
    required List<MemoryCard> results,
    required String Function(MemoryCard card) titleOf,
    List<String> Function(MemoryCard card)? snippetsOf,
  }) {
    String cut(String s, int max) => s.length <= max ? s : s.substring(0, max).trimRight();
    final cards = <SynthesisCardInput>[];
    for (final card in results) {
      if (cards.length == maxSynthesisCards) break;
      final text = card.summary?.trim();
      final firstText = card.rawInputs
          .map((r) => r.text?.trim())
          .whereType<String>()
          .where((t) => t.isNotEmpty)
          .firstOrNull;
      final summary = (text != null && text.isNotEmpty) ? text : firstText;
      cards.add(
        SynthesisCardInput(
          ref: cards.length + 1,
          id: card.id,
          headline: cut(titleOf(card), 200),
          summary: summary == null ? null : cut(summary, 1000),
          snippets: [
            for (final s in (snippetsOf?.call(card) ?? const <String>[]))
              if (s.trim().isNotEmpty) cut(s.trim(), 400),
          ].take(3).toList(),
          createdAt: card.createdAt,
        ),
      );
    }
    return SynthesisRequest(
      question: cut(question.trim(), 500),
      now: now,
      timezone: timezone,
      utcOffset: utcOffset,
      cards: cards,
    );
  }
}

/// One line of an answer and the cards it cites.
class AnswerBullet {
  const AnswerBullet(this.text, this.refs);

  final String text;

  /// Refs of the request, each at least 1, without repeats, in the order given.
  final List<int> refs;

  @override
  bool operator ==(Object other) =>
      other is AnswerBullet && other.text == text && _same(other.refs, refs);

  @override
  int get hashCode => Object.hash(text, Object.hashAll(refs));

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() => 'AnswerBullet($text, $refs)';
}

/// Checks what a model returned before anything is shown (spec 04, task 5.2, PBT P10b).
///
/// The model is not trusted: it can cite a card that was never sent, cite nothing, return the
/// wrong shape, or write `[7]` into its own sentence. Whatever it returns, the result only ever
/// cites refs of the request.
abstract final class Citations {
  static final _marker = RegExp(r'\s*\[\s*\d+(?:\s*[,;]\s*\d+)*\s*\]');

  /// [text] without citation markers (also ones that only appear once an inner one is gone, as in [1 [2]]), single-spaced and trimmed.
  static String _withoutMarkers(String text) {
    var t = text;
    while (true) {
      final next = t.replaceAll(_marker, '');
      if (next == t) break;
      t = next;
    }
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// The bullets of [raw] that survive: valid refs only (integers that were sent, each once),
  /// no bullet left without one or without text, citation markers removed from the text, and
  /// at most [maxBullets]. [raw] is the decoded JSON of `{"bullets": [{"text", "refs"}]}`;
  /// any other shape gives an empty answer. Never throws.
  static List<AnswerBullet> validate(
    Object? raw, {
    required Set<int> sentRefs,
    int maxBullets = maxAnswerBullets,
  }) {
    final list = raw is Map ? raw['bullets'] : null;
    if (list is! List) return const [];
    final out = <AnswerBullet>[];
    for (final item in list) {
      if (out.length >= maxBullets) break;
      if (item is! Map) continue;
      final text = item['text'];
      final refs = item['refs'];
      if (text is! String || refs is! List) continue;
      final valid = <int>[];
      for (final r in refs) {
        final n = switch (r) {
          final int i => i,
          final double d when d.isFinite && d == d.truncateToDouble() => d.toInt(),
          _ => null,
        };
        if (n != null && sentRefs.contains(n) && !valid.contains(n)) valid.add(n);
      }
      final clean = _withoutMarkers(text);
      if (valid.isEmpty || clean.isEmpty) continue;
      out.add(
        AnswerBullet(clean.length > 400 ? clean.substring(0, 400).trimRight() : clean, valid),
      );
    }
    return out;
  }

  /// Pairs of card ids that one bullet cites together, each pair once with the smaller id first.
  /// The Astral Threads draw them in terracotta.
  static List<(String, String)> coCitedPairs(
    List<AnswerBullet> bullets,
    String? Function(int ref) idOf,
  ) {
    final seen = <String>{};
    final out = <(String, String)>[];
    for (final b in bullets) {
      final ids = [for (final r in b.refs) ?idOf(r)];
      for (var i = 0; i < ids.length; i++) {
        for (var j = i + 1; j < ids.length; j++) {
          final a = ids[i].compareTo(ids[j]) <= 0 ? ids[i] : ids[j];
          final c = ids[i].compareTo(ids[j]) <= 0 ? ids[j] : ids[i];
          if (a != c && seen.add('$a|$c')) out.add((a, c));
        }
      }
    }
    return out;
  }
}
