@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/arbitraries.dart';
import '../support/pbt.dart';

/// Requirement 8.2 / GR-03: the Scribe never proposes an expiry from text with no
/// explicit expiry intent, and a cue reaches a time expression only within 6 words.
void main() {
  configurePbt();

  // Words with no expiry cue, no keeping word and no date or time meaning.
  const neutral = [
    'buy',
    'milk',
    'call',
    'dentist',
    'dinner',
    'maya',
    'paper',
    'ideas',
    'garden',
    'lamp',
    'notes',
    'river',
    'window',
    'book',
    'idea',
    'draft',
    'plan',
    'recipe',
    'photo',
    'ticket',
    'bring',
    'finish',
    'review',
    'chapter',
    'invoice',
    'poster',
    'bicycle',
    'coffee',
    'tea',
  ];

  // Time expressions, including the weak cues "for N units" and "until X".
  const times = [
    'tomorrow',
    'Friday',
    'next Tuesday',
    'Dec 4',
    '12/04',
    'at 8pm',
    'tonight',
    'in 2 hours',
    'in 3 days',
    'for 24 hours',
    'for 3 days',
    'until Friday',
    'till noon',
    'on 2027-01-09',
  ];

  const strongCues = ['delete', 'expires', 'self-destruct', 'temporary', 'disappear'];
  const keepingWords = ['keep', 'save', 'remember', 'only', 'valid', 'password', 'code'];

  final offsetArb = integer(min: -12 * 60, max: 14 * 60).map((m) => Duration(minutes: m));

  Arbitrary<String> neutralPiece() => combine2(
    list(constantFrom(neutral), minLength: 0, maxLength: 5),
    nullable(constantFrom(times)),
  ).map((p) => [...p.$1, if (p.$2 != null) p.$2!].join(' '));

  final joinerArb = constantFrom([' ', '. ', ', ', '\n', ' and ']);

  property('property: appending text with no expiry intent never creates an expiry', () {
    forAll(combine4(instantArb(), offsetArb, neutralPiece(), combine2(joinerArb, neutralPiece())), (
      p,
    ) {
      final (at, offset, base, tail) = p;
      expect(ExpiryIntentDetector.detect(base, capturedAt: at, utcOffset: offset), isNull);
      final appended = '$base${tail.$1}${tail.$2}';
      expect(
        ExpiryIntentDetector.detect(appended, capturedAt: at, utcOffset: offset),
        isNull,
        reason: appended,
      );
    });
  });

  property('property: a bare date or time, with no cue, never expires', () {
    forAll(combine3(instantArb(), offsetArb, constantFrom(times)), (p) {
      final (at, offset, time) = p;
      expect(
        ExpiryIntentDetector.detect('buy milk $time', capturedAt: at, utcOffset: offset),
        isNull,
      );
    });
  });

  property('property: a strong cue reaches a time expression within 6 words, not 7', () {
    final fillerArb = list(constantFrom(neutral), minLength: 0, maxLength: 12);
    forAll(
      combine4(
        instantArb(),
        offsetArb,
        combine2(constantFrom(strongCues), constantFrom(['tomorrow', 'Friday', 'Dec 4'])),
        fillerArb,
      ),
      (p) {
        final (at, offset, cueAndTime, filler) = p;
        final text = '${cueAndTime.$1} ${filler.join(' ')} ${cueAndTime.$2}';
        final found = ExpiryIntentDetector.detect(text, capturedAt: at, utcOffset: offset);
        if (filler.length <= ExpiryIntentDetector.maxTokenGap) {
          expect(found, isNotNull, reason: text);
        } else {
          expect(found, isNull, reason: text);
        }
      },
    );
  });

  property('property: a keeping word turns "for N units" into an expiry, its absence does not', () {
    forAll(
      combine4(
        instantArb(),
        offsetArb,
        constantFrom(keepingWords),
        constantFrom(['for 24 hours', 'for 3 days', 'until Friday']),
      ),
      (p) {
        final (at, offset, keep, weak) = p;
        expect(
          ExpiryIntentDetector.detect('$keep this $weak', capturedAt: at, utcOffset: offset),
          isNotNull,
        );
        expect(
          ExpiryIntentDetector.detect('buy this $weak', capturedAt: at, utcOffset: offset),
          isNull,
        );
      },
    );
  });

  property('property: any proposal is strictly after the capture and inside the text', () {
    final wordArb = constantFrom([...neutral, ...times, ...strongCues, ...keepingWords]);
    forAll(combine3(instantArb(), offsetArb, list(wordArb, minLength: 1, maxLength: 14)), (p) {
      final (at, offset, words) = p;
      final text = words.join(' ');
      final found = ExpiryIntentDetector.detect(text, capturedAt: at, utcOffset: offset);
      if (found != null) {
        expect(found.expiresAt.isAfter(at.toUtc()), isTrue, reason: text);
        expect(text.contains(found.sourceSpan), isTrue, reason: text);
      }
    });
  });

  property('property: arbitrary text never throws', () {
    forAll(combine3(instantArb(), offsetArb, textArb(maxLength: 200)), (p) {
      final (at, offset, text) = p;
      ExpiryIntentDetector.detect(text, capturedAt: at, utcOffset: offset);
    });
  });
}
