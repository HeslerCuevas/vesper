import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  List<String> urls(String s) => UrlExtractor.urls(s);

  group('explicit URLs', () {
    final cases = <String, List<String>>{
      'see https://example.com/a?b=1#c now': ['https://example.com/a?b=1#c'],
      'HTTP://Example.COM': ['HTTP://Example.COM'],
      'link: https://example.com/path.': ['https://example.com/path'],
      'is it https://example.com/a, or https://example.org/b?': [
        'https://example.com/a',
        'https://example.org/b',
      ],
      '(see https://example.com/x)': ['https://example.com/x'],
      'https://en.wikipedia.org/wiki/Dart_(language) is long': [
        'https://en.wikipedia.org/wiki/Dart_(language)',
      ],
      'wow "https://example.com/q"!': ['https://example.com/q'],
      '<https://example.com/angle>': ['https://example.com/angle'],
      'port https://localhost:8080/x': ['https://localhost:8080/x'],
      'https://': <String>[],
      'https:// nothing': <String>[],
    };
    cases.forEach((input, expected) {
      test(input, () => expect(urls(input), expected));
    });
  });

  group('bare domains', () {
    final cases = <String, List<String>>{
      'check example.com tomorrow': ['https://example.com'],
      'try www.example.org/page.': ['https://www.example.org/page'],
      'repo at github.com/flutter/flutter/issues/1': [
        'https://github.com/flutter/flutter/issues/1',
      ],
      'docs.flutter.dev is nice': ['https://docs.flutter.dev'],
      'Great site, vesper.app!': ['https://vesper.app'],
      'my.sub-domain.co/x?y=2': ['https://my.sub-domain.co/x?y=2'],
    };
    cases.forEach((input, expected) {
      test(input, () => expect(urls(input), expected));
    });
  });

  group('false positives', () {
    for (final input in [
      'notes.txt and photo.jpeg',
      'e.g. this and i.e. that',
      'version 1.2.3 shipped',
      'mail me at jane.doe@example.com please',
      'ready.Then go',
      'price is 3.50 dollars',
      'a..b',
      '',
      '   ',
      'example.comfy',
    ]) {
      test('"$input" has no URL', () => expect(urls(input), isEmpty));
    }
  });

  group('deduplication and order', () {
    test('same URL in different spellings counts once', () {
      expect(
        urls('https://example.com/a and https://www.example.com/a/ and https://EXAMPLE.com/a'),
        ['https://example.com/a'],
      );
    });

    test('a bare domain already written as a full URL is not repeated', () {
      expect(urls('https://example.com/a then example.com/a'), ['https://example.com/a']);
    });

    test('different query strings are different URLs', () {
      expect(urls('https://example.com/?a=1 https://example.com/?a=2'), hasLength(2));
    });

    test('results follow reading order and report spans', () {
      const text = 'first example.org then https://example.com/z';
      final found = UrlExtractor.extract(text);
      expect(found.map((u) => u.url), ['https://example.org', 'https://example.com/z']);
      expect(found[0].span.slice(text), 'example.org');
      expect(found[1].span.slice(text), 'https://example.com/z');
    });
  });
}
