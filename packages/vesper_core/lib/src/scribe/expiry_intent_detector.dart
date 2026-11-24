import '../model/action_item.dart' show DueGranularity;
import '../model/digest.dart' show ExpiryProposal;
import 'char_span.dart';
import 'temporal_resolver.dart';

/// Detects an explicit intent for a card to expire (Requirement 8.2, GR-03).
///
/// An expiry needs BOTH a cue and a time expression, so a bare date such as "dinner on
/// Friday" never expires anything:
///
/// - **Strong cues** (a verb or noun about ending): `delete`, `expire(s)`, `expiry`,
///   `self-destruct`, `disappear`, `vanish`, `erase`, `temporary`, `ephemeral`. The time
///   expression must be within [maxTokenGap] words of the cue, in the same sentence, and
///   the cue must not be negated ("don't delete", "never expires").
/// - **Weak cues** (`for 24 hours`, `until Friday`) are also ordinary prose ("I studied
///   for 2 hours", "I'm away until Friday"), so they count only when a keeping word
///   (`keep`, `save`, `remember`, `only`, `valid`, `password`, `code`...) appears in the
///   four words before them.
///
/// Day-level phrases expire at the END of that local day, so a card never dissolves
/// earlier than the user said. Durations ("for 3 days", "in 2 hours") are exact offsets
/// from the capture. A proposal that would already be due is dropped.
abstract final class ExpiryIntentDetector {
  /// How many words may sit between a strong cue and its time expression.
  static const maxTokenGap = 6;

  /// The first expiry proposed by [text], or null when it states no expiry intent.
  ///
  /// Pass [resolved] (the output of [TemporalResolver.resolve] for the same arguments) to
  /// skip resolving the text a second time.
  static ExpiryProposal? detect(
    String text, {
    required DateTime capturedAt,
    required Duration utcOffset,
    List<ResolvedTime>? resolved,
  }) {
    if (text.isEmpty) return null;
    final captured = capturedAt.toUtc();
    final tokens = _tokenize(text);
    if (tokens.isEmpty) return null;

    final exprs = _expressions(text, captured, utcOffset, tokens, resolved);
    for (final e in exprs) {
      if (!e.instant.isAfter(captured)) continue;

      final cue = _strongCueFor(text, tokens, e);
      if (cue != null) return _proposal(text, e, cue, tokens);

      if (e.weakCueToken != null && _hasKeepingWord(text, tokens, e.weakCueToken!)) {
        return ExpiryProposal(
          expiresAt: e.instant,
          sourceSpan: CharSpan(tokens[e.weakCueToken!].span.start, e.span.end).slice(text),
        );
      }
    }
    return null;
  }

  // -------------------------------------------------------------- expressions

  static List<_Expr> _expressions(
    String text,
    DateTime captured,
    Duration utcOffset,
    List<_Token> tokens,
    List<ResolvedTime>? resolved,
  ) {
    final out = <_Expr>[];

    // Durations first, so "in 2 days" counts as an exact offset and not as a date.
    final durationSpans = <CharSpan>[];
    for (final m in _durationRe.allMatches(text)) {
      final n = TemporalResolver.parseCount(m.group(2)!.toLowerCase());
      if (n == null || n <= 0) continue;
      final unit = m.group(3)!.toLowerCase();
      final instant = _plus(captured, utcOffset, n, unit);
      if (instant == null) continue;
      final span = CharSpan(m.start, m.end);
      durationSpans.add(span);
      final first = _firstTokenAt(tokens, span.start);
      out.add(
        _Expr(
          span: span,
          instant: instant,
          firstToken: first,
          lastToken: _lastTokenBefore(tokens, span.end),
          weakCueToken: m.group(1)!.toLowerCase() == 'for' ? first : null,
        ),
      );
    }

    final times =
        resolved ?? TemporalResolver.resolve(text, capturedAt: captured, utcOffset: utcOffset);
    for (final r in times) {
      if (durationSpans.any(r.sourceSpan.overlaps)) continue;
      final first = _firstTokenAt(tokens, r.sourceSpan.start);
      final last = _lastTokenBefore(tokens, r.sourceSpan.end);
      final before = first - 1;
      final untilCue = before >= 0 && _untilWords.contains(tokens[before].lower) ? before : null;
      out.add(
        _Expr(
          span: r.sourceSpan,
          instant: _expiryInstant(r, utcOffset),
          firstToken: first,
          lastToken: last,
          weakCueToken: untilCue,
        ),
      );
    }
    out.sort((a, b) => a.span.start.compareTo(b.span.start));
    return out;
  }

  /// Day phrases dissolve at the end of the named local day.
  static DateTime _expiryInstant(ResolvedTime r, Duration utcOffset) {
    if (r.granularity == DueGranularity.time) return r.instant;
    final day = r.wallClock(utcOffset);
    return TemporalResolver.toInstant(TemporalResolver.addCalendarDays(day, 1), utcOffset);
  }

  static DateTime? _plus(DateTime captured, Duration utcOffset, int n, String unit) {
    if (unit.startsWith('min')) return n > 100000 ? null : captured.add(Duration(minutes: n));
    if (unit.startsWith('h')) return n > 10000 ? null : captured.add(Duration(hours: n));
    final days = unit.startsWith('w') ? n * 7 : n;
    if (days > 3650) return null;
    // Calendar days at the same local time of day, not days * 24 hours.
    final wall = captured.add(utcOffset);
    final target = DateTime.utc(
      wall.year,
      wall.month,
      wall.day + days,
      wall.hour,
      wall.minute,
      wall.second,
    );
    return TemporalResolver.toInstant(target, utcOffset);
  }

  // -------------------------------------------------------------------- cues

  /// The strong cue token nearest to [e], or null.
  static int? _strongCueFor(String text, List<_Token> tokens, _Expr e) {
    int? best;
    var bestGap = maxTokenGap + 1;

    // Cue before the expression.
    for (var i = e.firstToken - 1; i >= 0 && e.firstToken - 1 - i <= maxTokenGap; i--) {
      if (_sentenceBreak(text, tokens[i].span.end, e.span.start)) break;
      if (_strongCues.contains(tokens[i].lower) && !_negated(tokens, i)) {
        final gap = e.firstToken - 1 - i;
        if (gap < bestGap) {
          best = i;
          bestGap = gap;
        }
        break;
      }
    }

    // Cue after the expression ("tomorrow, delete this").
    for (var i = e.lastToken + 1; i < tokens.length && i - e.lastToken - 1 <= maxTokenGap; i++) {
      if (_sentenceBreak(text, e.span.end, tokens[i].span.start)) break;
      if (_strongCues.contains(tokens[i].lower) && !_negated(tokens, i)) {
        final gap = i - e.lastToken - 1;
        if (gap < bestGap) {
          best = i;
          bestGap = gap;
        }
        break;
      }
    }
    return best;
  }

  static ExpiryProposal _proposal(String text, _Expr e, int cueToken, List<_Token> tokens) =>
      ExpiryProposal(
        expiresAt: e.instant,
        sourceSpan: e.span.union(tokens[cueToken].span).slice(text),
      );

  static bool _negated(List<_Token> tokens, int cue) {
    for (var i = cue - 1; i >= 0 && i >= cue - 2; i--) {
      if (_negations.contains(tokens[i].lower)) return true;
    }
    return false;
  }

  static bool _hasKeepingWord(String text, List<_Token> tokens, int cueToken) {
    for (var i = cueToken - 1; i >= 0 && i >= cueToken - 4; i--) {
      if (_sentenceBreak(text, tokens[i].span.end, tokens[cueToken].span.start)) break;
      if (_keepingWords.contains(tokens[i].lower)) return true;
    }
    return false;
  }

  /// True when a sentence ends or a line breaks between [from] and [to].
  static bool _sentenceBreak(String text, int from, int to) {
    if (to <= from) return false;
    return _breakRe.hasMatch(text.substring(from, to));
  }

  // ------------------------------------------------------------------ tokens

  static List<_Token> _tokenize(String text) => [
    for (final m in _tokenRe.allMatches(text))
      _Token(CharSpan(m.start, m.end), m.group(0)!.toLowerCase()),
  ];

  static int _firstTokenAt(List<_Token> tokens, int offset) {
    for (var i = 0; i < tokens.length; i++) {
      if (tokens[i].span.end > offset) return i;
    }
    return tokens.length;
  }

  static int _lastTokenBefore(List<_Token> tokens, int offset) {
    for (var i = tokens.length - 1; i >= 0; i--) {
      if (tokens[i].span.start < offset) return i;
    }
    return -1;
  }

  static final _tokenRe = RegExp(r"[\p{L}\p{N}]+(?:['\u2019\-][\p{L}\p{N}]+)*", unicode: true);

  static final _durationRe = RegExp(
    r'\b(for|in|after|within)\s+(\d{1,5}|an?|one|two|three|four|five|six|seven|eight|nine|ten|'
    r'eleven|twelve)\s*(minutes?|mins?|hours?|hrs?|days?|weeks?)\b',
    caseSensitive: false,
  );

  // A full stop followed by a space, `!`, `?` or a line break ends a sentence.
  static final _breakRe = RegExp(r'[!?]|\.(?:\s|$)|\n');

  static const _strongCues = <String>{
    'delete',
    'deletes',
    'deleting',
    'auto-delete',
    'autodelete',
    'expire',
    'expires',
    'expiring',
    'expiry',
    'expiration',
    'self-destruct',
    'selfdestruct',
    'destruct',
    'destructs',
    'disappear',
    'disappears',
    'vanish',
    'vanishes',
    'erase',
    'erases',
    'temporary',
    'temporarily',
    'ephemeral',
  };

  static const _untilWords = <String>{'until', 'till'};

  static const _negations = <String>{
    'no',
    'not',
    'never',
    "don't",
    'dont',
    "doesn't",
    'doesnt',
    "won't",
    'wont',
    "shouldn't",
    "mustn't",
    'without',
    'don\u2019t',
    'doesn\u2019t',
    'won\u2019t',
  };

  static const _keepingWords = <String>{
    'keep',
    'save',
    'store',
    'hold',
    'remember',
    'only',
    'valid',
    'available',
    'password',
    'passcode',
    'code',
    'pin',
    'otp',
    'token',
    'temp',
  };
}

class _Token {
  const _Token(this.span, this.lower);
  final CharSpan span;
  final String lower;
}

class _Expr {
  const _Expr({
    required this.span,
    required this.instant,
    required this.firstToken,
    required this.lastToken,
    required this.weakCueToken,
  });

  final CharSpan span;
  final DateTime instant;
  final int firstToken;
  final int lastToken;

  /// Index of the token that makes this a weak cue (`for`, `until`), if any.
  final int? weakCueToken;
}
