import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 04, tasks 3.1 and 3.2 (the pure part): which words to underline, and which moment of
/// a recording a transcript match belongs to.
void main() {
  List<String> marked(String text, List<String> terms) => [
    for (final s in Highlighter.spans(text, terms)) s.slice(text),
  ];

  group('Highlighter.spans', () {
    test('matches the start of a word and marks the whole word', () {
      expect(marked('Notes about pricing models', ['pric']), ['pricing']);
      expect(marked('Notes about pricing models', ['mod', 'note']), ['Notes', 'models']);
    });

    test('never matches inside a word', () {
      expect(marked('The terrain is flat', ['rain']), isEmpty);
      expect(marked('overpricing', ['pricing']), isEmpty);
    });

    test('ignores case and accents without moving offsets', () {
      const text = 'Un CAFÉ crème à Lisboa';
      expect(marked(text, ['cafe', 'creme', 'a']), ['CAFÉ', 'crème', 'à']);
      expect(Highlighter.fold(text).length, text.length);
    });

    test('merges overlapping and touching matches, in order', () {
      const text = 'pricing price pricey';
      expect(marked(text, ['pric', 'price', 'pricing']), ['pricing', 'price', 'pricey']);
      expect(Highlighter.spans(text, ['price']), [const CharSpan(8, 13), const CharSpan(14, 20)]);
    });

    test('repeats are all found', () {
      expect(marked('car cart car', ['car']), ['car', 'cart', 'car']);
    });

    test('punctuation ends a word, digits belong to it', () {
      expect(marked('(pricing), "models"; v2.1 3pm', ['pricing', 'models', '3p']), [
        'pricing',
        'models',
        '3pm',
      ]);
    });

    test('empty text, empty terms and blank terms give nothing', () {
      expect(Highlighter.spans('', ['a']), isEmpty);
      expect(Highlighter.spans('abc', const []), isEmpty);
      expect(Highlighter.spans('abc', ['', '  ']), isEmpty);
    });

    test('characters whose lower case is longer keep their place', () {
      const text = 'İstanbul trip';
      for (final s in Highlighter.spans(text, ['trip'])) {
        expect(s.slice(text), 'trip');
      }
    });
  });

  group('TranscriptLocator', () {
    const segments = [
      TranscriptSegment(text: 'We start with the weather', startSec: 0, endSec: 5),
      TranscriptSegment(text: '', startSec: 5, endSec: 6),
      TranscriptSegment(text: 'then the printer invoice arrives', startSec: 6.5, endSec: 12),
      TranscriptSegment(text: 'and Carlos calls at noon', startSec: 12, endSec: 15),
    ];

    test('joined matches the search document: blank segments are skipped', () {
      expect(
        TranscriptLocator.joined(segments),
        'We start with the weather\nthen the printer invoice arrives\nand Carlos calls at noon',
      );
    });

    test('an offset in the joined text belongs to its segment', () {
      final text = TranscriptLocator.joined(segments);
      expect(TranscriptLocator.segmentAtOffset(segments, 0), 0);
      expect(TranscriptLocator.segmentAtOffset(segments, text.indexOf('printer')), 2);
      expect(TranscriptLocator.segmentAtOffset(segments, text.indexOf('Carlos')), 3);
      expect(TranscriptLocator.segmentAtOffset(segments, text.length), 3);
      expect(TranscriptLocator.segmentAtOffset(segments, text.length + 1), isNull);
      expect(TranscriptLocator.segmentAtOffset(segments, -1), isNull);
    });

    test('the first matching segment gives the time to play from', () {
      final m = TranscriptLocator.firstMatch(segments, ['invoice'])!;
      expect(m.index, 2);
      expect(m.seekSec, 6.5);
      expect(m.span.slice(segments[2].text), 'invoice');
      expect(TranscriptLocator.firstMatch(segments, ['carl', 'weather'])!.index, 0);
    });

    test('no match, or an unusable time, gives nothing', () {
      expect(TranscriptLocator.firstMatch(segments, ['zebra']), isNull);
      expect(
        TranscriptLocator.firstMatch(
          const [TranscriptSegment(text: 'hello', startSec: double.nan, endSec: 1)],
          ['hello'],
        ),
        isNull,
      );
      expect(
        TranscriptLocator.firstMatch(
          const [TranscriptSegment(text: 'hello', startSec: -2, endSec: 1)],
          ['hello'],
        )!.seekSec,
        0,
      );
    });
  });
}
