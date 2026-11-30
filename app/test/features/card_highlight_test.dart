import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/features/search/card_highlight.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  group('windowAround', () {
    test('a match near the start leaves the text alone', () {
      const text = 'Pricing copy and a demo clip';
      final spans = Highlighter.spans(text, ['pricing']);
      final w = windowAround(text, spans);
      expect(w.text, text);
      expect(w.spans, spans);
    });

    test('a far match is brought into view, on a word start, with an ellipsis', () {
      const text =
          'Most of them sit between nine and fifteen dollars a month. The pricing page of the '
          'nearest one hides the annual plan.';
      final spans = Highlighter.spans(text, ['pricing']);
      final w = windowAround(text, spans);
      expect(w.text.startsWith('… '), isTrue);
      expect(w.text.length, lessThan(text.length));
      expect(w.spans.map((s) => s.slice(w.text)), ['pricing']);
      expect(w.text.indexOf('pricing'), lessThan(50));
      expect(w.text.substring(2).split(' ').first, isNotEmpty);
    });

    test('later matches move with the cut', () {
      const text = 'aaaa bbbb cccc dddd eeee ffff gggg hhhh iiii pricing jjjj kkkk pricing';
      final w = windowAround(text, Highlighter.spans(text, ['pricing']));
      expect(w.spans.map((s) => s.slice(w.text)), ['pricing', 'pricing']);
    });
  });
}
