import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  // Tuesday 2026-11-24, 16:10 at UTC-04:00.
  final captured = DateTime.utc(2026, 11, 24, 20, 10);
  const offset = Duration(hours: -4);

  ExpiryProposal? detect(String text) =>
      ExpiryIntentDetector.detect(text, capturedAt: captured, utcOffset: offset);

  group('proposes an expiry', () {
    final cases = <String, DateTime>{
      // Exact durations from the capture.
      'Wifi password for 24 hours': DateTime.utc(2026, 11, 25, 20, 10),
      'this expires in 2 hours': DateTime.utc(2026, 11, 24, 22, 10),
      'delete after 3 days': DateTime.utc(2026, 11, 27, 20, 10),
      'delete this in 45 minutes': DateTime.utc(2026, 11, 24, 20, 55),
      'self-destruct in an hour': DateTime.utc(2026, 11, 24, 21, 10),
      // Day phrases dissolve at the end of the named local day (04:00 UTC next day).
      'delete tomorrow': DateTime.utc(2026, 11, 26, 4),
      'Delete this tomorrow.': DateTime.utc(2026, 11, 26, 4),
      'keep this until Friday': DateTime.utc(2026, 11, 28, 4),
      'only need the file till Dec 4': DateTime.utc(2026, 12, 5, 4),
      'This note expires on Dec 4 at 8pm': DateTime.utc(2026, 12, 5),
      // The cue may come after the time.
      'Tomorrow evening, delete this': DateTime.utc(2026, 11, 26, 4),
      'temporary parking spot until 6pm': DateTime.utc(2026, 11, 24, 22),
      'door code valid for 3 days': DateTime.utc(2026, 11, 27, 20, 10),
    };
    cases.forEach((input, expected) {
      test(input, () => expect(detect(input)?.expiresAt, expected));
    });

    test('the source span runs from the cue to the end of the time phrase', () {
      const text = 'Please delete this tomorrow, thanks';
      expect(detect(text)!.sourceSpan, 'delete this tomorrow');
    });
  });

  group('never proposes an expiry without explicit intent', () {
    for (final input in [
      '',
      'Dinner with Maya on Friday at 8pm',
      'Call the dentist tomorrow',
      'Dec 4 is the deadline',
      'Meeting notes from 12/04',
      'in 2 hours I have a call',
      'I studied for 2 hours',
      'I am in Paris until Friday',
      'We waited for 3 days',
      'remember to buy milk tomorrow',
      'the code is 4/12',
      // negated cues
      "don't delete this tomorrow",
      'this never expires in 2 hours of use',
      'do not delete until Friday',
      // cue and time too far apart (7 words between them)
      'delete one two three four five six seven tomorrow',
      // cue and time in different sentences
      'Please delete it. Dinner is tomorrow.',
      // already due
      'delete on 12/04/2020',
    ]) {
      test('"$input"', () => expect(detect(input), isNull));
    }

    test('a bare date never triggers expiry', () {
      for (final date in ['tomorrow', 'Friday', 'Dec 4', '12/04', 'next Tuesday', 'at 8pm']) {
        expect(detect('Buy gift $date'), isNull, reason: date);
      }
    });
  });

  group('token gap', () {
    test('six words between the cue and the time still counts', () {
      expect(detect('delete one two three four five six tomorrow'), isNotNull);
    });

    test('seven words do not', () {
      expect(detect('delete one two three four five six seven tomorrow'), isNull);
    });
  });
}
