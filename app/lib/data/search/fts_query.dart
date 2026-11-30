/// Builds FTS5 `MATCH` expressions from what a person typed, so nothing they type can be
/// read as FTS5 syntax.
///
/// Every token is reduced to letters and digits and then double-quoted, so punctuation
/// (`?`, `'`, `"`, `-`, `:`, `*`, parentheses) and the operators `AND`, `OR`, `NOT` and
/// `NEAR` are searched for as ordinary words and never raise a syntax error.
abstract final class FtsQuery {
  static final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  /// The longest token kept. Longer runs are almost certainly pasted junk.
  static const maxTokenLength = 64;

  /// The most terms in one expression.
  static const maxTerms = 24;

  /// Lower-case letter and digit runs of [raw], in order, without duplicates.
  static List<String> tokens(String raw) {
    final out = <String>[];
    for (final m in _word.allMatches(raw.toLowerCase())) {
      var t = m.group(0)!;
      if (t.length > maxTokenLength) t = t.substring(0, maxTokenLength);
      if (!out.contains(t)) out.add(t);
    }
    return out;
  }

  /// `"a"* OR "b"*`: any term, each a prefix. Null when nothing is left to search for.
  static String? anyPrefix(Iterable<String> terms) {
    final tokens = <String>[];
    for (final term in terms) {
      for (final t in FtsQuery.tokens(term)) {
        if (!tokens.contains(t)) tokens.add(t);
      }
    }
    if (tokens.isEmpty) return null;
    return tokens.take(maxTerms).map((t) => '"$t"*').join(' OR ');
  }

  /// `"carlos mendez"`: one exact phrase. Null when [name] has no letters or digits.
  static String? phrase(String name) {
    final t = tokens(name);
    if (t.isEmpty) return null;
    // Words of a phrase may repeat, so rebuild from every run, not the deduplicated list.
    final words = [for (final m in _word.allMatches(name.toLowerCase())) m.group(0)!];
    return '"${words.take(maxTerms).map((w) => w.length > maxTokenLength ? w.substring(0, maxTokenLength) : w).join(' ')}"';
  }

  /// The expression for a person: the full name, or the first name alone when the name has
  /// more than one word. Null when nothing is searchable.
  static String? person(String name) {
    final full = phrase(name);
    if (full == null) return null;
    final words = [for (final m in _word.allMatches(name.toLowerCase())) m.group(0)!];
    if (words.length > 1 && words.first.length >= 3) return '($full OR "${words.first}")';
    return full;
  }

  /// The whole expression: every person must be mentioned, and at least one term must match.
  /// Null when there is neither.
  static String? build({Iterable<String> terms = const [], Iterable<String> people = const []}) {
    final parts = <String>[for (final p in people) ?person(p)];
    final any = anyPrefix(terms);
    if (any != null) parts.add('($any)');
    return parts.isEmpty ? null : parts.join(' AND ');
  }
}
