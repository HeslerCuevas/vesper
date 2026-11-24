import 'char_span.dart';

/// A URL found in captured text.
class ExtractedUrl {
  const ExtractedUrl({required this.url, required this.span});

  /// The URL to fetch. Bare domains (`example.com/a`) get an `https://` scheme.
  final String url;

  /// Where the URL was written in the capture (before any normalization).
  final CharSpan span;

  @override
  String toString() => 'ExtractedUrl($url, $span)';
}

/// Finds URLs in captured text (REQ-CAP, Requirement 8.1).
///
/// Two passes: explicit `http(s)://` URLs first, then bare domains that end in a known
/// top-level domain (so `notes.txt`, `e.g.` and `v1.2.3` are never links). Trailing
/// sentence punctuation is not part of the URL, and a closing parenthesis only stays
/// when the URL opened one (Wikipedia style). Results are in reading order and
/// deduplicated by host (without `www.`), path (without a trailing slash) and query.
abstract final class UrlExtractor {
  static final _schemeUrl = RegExp(r'''\bhttps?://[^\s<>"'`]+''', caseSensitive: false);

  // Labels: letters/digits/hyphen, not starting or ending with a hyphen.
  static const _label = r'[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?';
  static final _bareDomain = RegExp(
    r'(?<![\w@./:-])((?:' +
        _label +
        r'\.)+(?:' +
        _tlds +
        r'))(?![\w@-])(?::\d{2,5})?((?:/[^\s<>"' +
        "'" +
        r'`]*)?)',
    caseSensitive: false,
  );

  static const _tlds =
      'com|org|net|edu|gov|io|dev|app|co|ai|me|ly|so|to|tv|xyz|info|biz|us|uk|de|es|fr|it|nl|'
      'ca|au|jp|cn|in|br|mx|ar|cl|do|ru|ch|se|no|fi|pl|pt|be|at|ie|nz|eu|cc|fm|gg|sh|page|'
      'blog|site|online|store|tech|cloud|wiki|news|link|ink|art|design|studio|world|today|zone';

  static const _trailing = '.,;:!?)]}>\'"\u2019\u201D\u2026';

  /// Every distinct URL in [text], in order of appearance.
  static List<ExtractedUrl> extract(String text) {
    if (text.isEmpty) return const [];
    final found = <ExtractedUrl>[];
    final covered = <CharSpan>[];

    for (final m in _schemeUrl.allMatches(text)) {
      final end = _trimEnd(text, m.start, m.end);
      final raw = text.substring(m.start, end);
      if (!_hasHost(raw)) continue;
      final span = CharSpan(m.start, end);
      covered.add(span);
      found.add(ExtractedUrl(url: raw, span: span));
    }

    for (final m in _bareDomain.allMatches(text)) {
      final end = _trimEnd(text, m.start, m.end);
      final span = CharSpan(m.start, end);
      if (covered.any(span.overlaps)) continue;
      final raw = text.substring(m.start, end);
      found.add(ExtractedUrl(url: 'https://$raw', span: span));
    }

    found.sort((a, b) => a.span.start.compareTo(b.span.start));
    final seen = <String>{};
    return [
      for (final u in found)
        if (seen.add(_key(u.url))) u,
    ];
  }

  /// Just the URL strings, deduplicated, in order.
  static List<String> urls(String text) => [for (final u in extract(text)) u.url];

  static bool _hasHost(String url) {
    final rest = url.substring(url.indexOf('://') + 3);
    final host = rest.split(RegExp(r'[/?#]')).first;
    return host.isNotEmpty && host.contains(RegExp(r'[a-z0-9]', caseSensitive: false));
  }

  /// Returns [end] moved left past trailing punctuation that belongs to the sentence.
  static int _trimEnd(String text, int start, int end) {
    var e = end;
    while (e > start) {
      final ch = text[e - 1];
      if (!_trailing.contains(ch)) break;
      if (ch == ')') {
        final inside = text.substring(start, e);
        final opens = '('.allMatches(inside).length;
        final closes = ')'.allMatches(inside).length;
        if (closes <= opens) break; // balanced, so the parenthesis is part of the URL
      }
      e--;
    }
    return e;
  }

  static String _key(String url) {
    final u = Uri.tryParse(url);
    if (u == null || u.host.isEmpty) return url.toLowerCase();
    final host = u.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    var path = u.path;
    if (path.length > 1 && path.endsWith('/')) path = path.substring(0, path.length - 1);
    if (path == '/') path = '';
    return '$host$path${u.hasQuery ? '?${u.query}' : ''}';
  }
}
