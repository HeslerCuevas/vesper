@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// PBT P10b: every `[n]` and every cited ref of a synthesized answer maps to a card that was in
/// the request, whatever the model returned, and the parser never invents one.
void main() {
  configurePbt();

  // Refs the request may have used: any subset of 1..12.
  final sentArb = list(integer(min: 1, max: 12), maxLength: 12).map((l) => l.toSet());

  // Anything a model might put in a refs list: valid ints, ints out of range, doubles, strings,
  // null, nested lists.
  final refArb = oneOf([
    integer(min: -3, max: 20).map<Object?>((i) => i),
    float(min: -3, max: 20, nan: true, infinity: true).map<Object?>((d) => d),
    string(maxLength: 4).map<Object?>((s) => s),
    constant<Object?>(null),
    list(integer(min: 1, max: 12), maxLength: 2).map<Object?>((l) => l),
  ]);

  final textArb = oneOf([
    string(maxLength: 60).map<Object?>((s) => s),
    // Sentences with inline markers, valid and not.
    combine2(
      string(maxLength: 20),
      list(integer(min: 0, max: 30), minLength: 1, maxLength: 3),
    ).map<Object?>((p) => '${p.$1} [${p.$2.join(', ')}] ${p.$1}'),
    constant<Object?>(null),
    integer().map<Object?>((i) => i),
  ]);

  final bulletArb = oneOf([
    combine2(textArb, list(refArb, maxLength: 6)).map<Object?>((p) => {'text': p.$1, 'refs': p.$2}),
    combine2(textArb, constant<Object?>(null)).map<Object?>((p) => {'text': p.$1}),
    string(maxLength: 10).map<Object?>((s) => s),
    constant<Object?>(null),
    integer().map<Object?>((i) => i),
  ]);

  final outputArb = oneOf([
    list(bulletArb, maxLength: 10).map<Object?>((l) => {'bullets': l}),
    list(bulletArb, maxLength: 10).map<Object?>((l) => l),
    constant<Object?>(null),
    string(maxLength: 20).map<Object?>((s) => s),
    constant<Object?>({'bullets': 'none'}),
  ]);

  final marker = RegExp(r'\[\s*\d+(?:\s*[,;]\s*\d+)*\s*\]');

  property('property: an answer only ever cites cards that were sent', () {
    forAll(combine2(outputArb, sentArb), (p) {
      final (raw, sent) = p;
      final bullets = Citations.validate(raw, sentRefs: sent);
      for (final b in bullets) {
        expect(b.refs, isNotEmpty);
        expect(sent.containsAll(b.refs), isTrue, reason: '${b.refs} not in $sent');
        expect(b.refs.toSet().length, b.refs.length, reason: 'no repeated ref');
        expect(b.text, isNotEmpty);
        expect(b.text, b.text.trim());
        expect(b.text.length, lessThanOrEqualTo(400));
      }
    });
  });

  property('property: no bullet text carries a [n] marker, valid or not', () {
    forAll(combine2(outputArb, sentArb), (p) {
      for (final b in Citations.validate(p.$1, sentRefs: p.$2)) {
        expect(marker.hasMatch(b.text), isFalse, reason: b.text);
      }
    });
  });

  property('property: at most six bullets, whatever the model sent', () {
    forAll(combine2(outputArb, sentArb), (p) {
      expect(Citations.validate(p.$1, sentRefs: p.$2).length, lessThanOrEqualTo(maxAnswerBullets));
    });
  });

  property('property: validation never throws and is idempotent', () {
    forAll(combine2(outputArb, sentArb), (p) {
      final once = Citations.validate(p.$1, sentRefs: p.$2);
      final again = Citations.validate({
        'bullets': [
          for (final b in once) {'text': b.text, 'refs': b.refs},
        ],
      }, sentRefs: p.$2);
      expect(again, once);
    });
  });

  property('property: with nothing sent nothing is cited', () {
    forAll(outputArb, (raw) {
      expect(Citations.validate(raw, sentRefs: const {}), isEmpty);
    });
  });

  group('regressions and examples', () {
    final sent = {1, 2, 3};

    test('invalid refs are dropped, a bullet with none left is dropped', () {
      final bullets = Citations.validate({
        'bullets': [
          {
            'text': 'Carlos wants a transfer.',
            'refs': [1, 9, 2],
          },
          {
            'text': 'Invented.',
            'refs': [7],
          },
          {'text': 'No refs.', 'refs': <int>[]},
        ],
      }, sentRefs: sent);
      expect(bullets, [
        const AnswerBullet('Carlos wants a transfer.', [1, 2]),
      ]);
    });

    test('inline markers are removed from the text', () {
      final bullets = Citations.validate({
        'bullets': [
          {
            'text': 'It is due on the 5th [1] and the 6th [2, 9].',
            'refs': [1],
          },
        ],
      }, sentRefs: sent);
      expect(bullets.single.text, 'It is due on the 5th and the 6th.');
    });

    test('whole-number doubles count, other numbers and strings do not', () {
      final bullets = Citations.validate({
        'bullets': [
          {
            'text': 'A',
            'refs': [2.0, 1.5, '3', null, 3],
          },
        ],
      }, sentRefs: sent);
      expect(bullets.single.refs, [2, 3]);
    });

    test('the seventh bullet and beyond are cut', () {
      final bullets = Citations.validate({
        'bullets': [
          for (var i = 0; i < 9; i++)
            {
              'text': 'Bullet $i',
              'refs': [1],
            },
        ],
      }, sentRefs: sent);
      expect(bullets, hasLength(6));
      expect(bullets.last.text, 'Bullet 5');
    });

    test('wrong shapes give nothing', () {
      for (final raw in <Object?>[
        null,
        'x',
        3,
        <Object?>[],
        {'bullets': null},
        {'bullets': <String, Object?>{}},
      ]) {
        expect(Citations.validate(raw, sentRefs: sent), isEmpty, reason: '$raw');
      }
    });

    test('co-cited pairs list each pair of one bullet once, smaller id first', () {
      const ids = {1: 'b', 2: 'a', 3: 'c'};
      final pairs = Citations.coCitedPairs(const [
        AnswerBullet('x', [1, 2, 3]),
        AnswerBullet('y', [2, 1]),
        AnswerBullet('z', [3]),
        AnswerBullet('w', [4, 1]),
      ], (r) => ids[r]);
      expect(pairs, [('a', 'b'), ('b', 'c'), ('a', 'c')]);
    });
  });
}
