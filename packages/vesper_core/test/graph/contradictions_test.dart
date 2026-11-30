import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

final _now = DateTime.utc(2026, 11, 20, 20);

MemoryCard _card(String id, {String? text, List<String>? transcript, String? ocr}) => MemoryCard(
  id: id,
  createdAt: _now,
  lastInteractedAt: _now,
  rawInputs: [if (text != null) RawInput(id: '${id}_r', kind: Modality.text, order: 0, text: text)],
  modalities: const [Modality.text],
  digestion: const Digestion(status: DigestionStatus.indexed),
  transcriptSegments: transcript == null
      ? null
      : [
          for (final (i, t) in transcript.indexed)
            TranscriptSegment(text: t, startSec: i * 5.0, endSec: i * 5.0 + 4),
        ],
  ocrText: ocr,
  contextStamp: const ContextStamp(
    dayOfWeek: DayOfWeek.mon,
    timeOfDay: '20:12',
    utcOffsetMinutes: 0,
  ),
);

OracleContradiction _o({
  double confidence = 0.9,
  String newSpan = 'coffee is fine after lunch',
  String oldSpan = 'no coffee after 3 pm',
}) => OracleContradiction(
  targetCardId: 'old',
  confidence: confidence,
  newSpan: newSpan,
  oldSpan: oldSpan,
  explanation: 'You changed your mind.',
);

void main() {
  final newer = _card('new', text: 'Honestly, coffee is fine after lunch if I sleep well.');
  final older = _card('old', text: 'Rule for the month: no coffee after 3 pm. Sleep first.');

  group('ContradictionValidator.validate', () {
    test('keeps a contradiction whose two spans are in their own cards', () {
      final quotes = ContradictionValidator.validate(
        source: newer,
        target: older,
        contradiction: _o(),
      );
      expect(quotes, isNotNull);
      expect(quotes!.sourceSpan, 'coffee is fine after lunch');
      expect(quotes.targetSpan, 'no coffee after 3 pm');
    });

    test('a confidence under 0.7 is dropped, 0.7 itself is kept', () {
      for (final (c, kept) in [(0.69, false), (0.7, true), (1.0, true), (double.nan, false)]) {
        final quotes = ContradictionValidator.validate(
          source: newer,
          target: older,
          contradiction: _o(confidence: c),
        );
        expect(quotes != null, kept, reason: 'confidence $c');
      }
    });

    test('a span that is not in its card is dropped silently, whichever one it is', () {
      expect(
        ContradictionValidator.validate(
          source: newer,
          target: older,
          contradiction: _o(newSpan: 'tea is better'),
        ),
        isNull,
      );
      expect(
        ContradictionValidator.validate(
          source: newer,
          target: older,
          contradiction: _o(oldSpan: 'never any coffee'),
        ),
        isNull,
      );
    });

    test('the spans are not interchangeable: each must come from the card it is said to', () {
      expect(
        ContradictionValidator.validate(
          source: newer,
          target: older,
          contradiction: _o(newSpan: 'no coffee after 3 pm', oldSpan: 'coffee is fine after lunch'),
        ),
        isNull,
      );
    });

    test('case and line breaks do not matter, and the quote is returned as written', () {
      final wrapped = _card('old', text: 'Rule for the month:\nNo  Coffee\nafter 3 PM.');
      final quotes = ContradictionValidator.validate(
        source: newer,
        target: wrapped,
        contradiction: _o(oldSpan: 'no coffee after 3 pm'),
      );
      expect(quotes!.targetSpan, 'No  Coffee\nafter 3 PM');
      expect(wrapped.rawInputs.single.text, contains(quotes.targetSpan));
    });

    test('finds a span in a transcript or in OCR text', () {
      final voice = _card('old', transcript: ['I said', 'no coffee after 3 pm', 'and I meant it']);
      final scan = _card('old', ocr: 'RULE: no coffee after 3 pm');
      for (final target in [voice, scan]) {
        expect(
          ContradictionValidator.validate(source: newer, target: target, contradiction: _o()),
          isNotNull,
        );
      }
    });

    test('a span that is empty or too short is dropped', () {
      for (final span in ['', '   ', 'no', 'a b']) {
        expect(
          ContradictionValidator.validate(
            source: newer,
            target: older,
            contradiction: _o(newSpan: span),
          ),
          isNull,
          reason: '"$span"',
        );
      }
    });

    test('a card cannot contradict itself', () {
      expect(
        ContradictionValidator.validate(source: newer, target: newer, contradiction: _o()),
        isNull,
      );
    });
  });
}
