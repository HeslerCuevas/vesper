import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/features/stream/quiet_timestamp.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  // Wednesday, Nov 19 2025, 9:30 PM local.
  final now = DateTime(2025, 11, 19, 21, 30);

  group('quietTimestamp', () {
    test(
      'today',
      () => expect(quietTimestamp(DateTime(2025, 11, 19, 20, 12), now: now), 'Today, 8:12 PM'),
    );

    test('yesterday', () {
      expect(quietTimestamp(DateTime(2025, 11, 18, 18, 18), now: now), 'Yesterday, 6:18 PM');
    });

    test('a weekday within the last week', () {
      expect(quietTimestamp(DateTime(2025, 11, 17, 9, 6), now: now), 'Monday, 9:06 AM');
    });

    test('an older date in the same year', () {
      expect(quietTimestamp(DateTime(2025, 11, 3, 8, 5), now: now), 'Nov 3, 8:05 AM');
    });

    test('an older date from another year carries the year', () {
      expect(quietTimestamp(DateTime(2024, 12, 24, 23, 59), now: now), 'Dec 24, 2024, 11:59 PM');
    });

    test('midnight and noon read as 12', () {
      expect(quietTimestamp(DateTime(2025, 11, 19, 0, 5), now: now), 'Today, 12:05 AM');
      expect(quietTimestamp(DateTime(2025, 11, 19, 12, 0), now: now), 'Today, 12:00 PM');
    });

    test('a clock-skewed future card reads as today', () {
      expect(quietTimestamp(DateTime(2025, 11, 20, 8, 0), now: now), 'Today, 8:00 AM');
    });

    test('is a calendar day, not 24 hours', () {
      final lateNow = DateTime(2025, 11, 19, 0, 10);
      expect(quietTimestamp(DateTime(2025, 11, 18, 23, 50), now: lateNow), startsWith('Yesterday'));
    });

    test('never contains a separator glyph', () {
      final text = quietTimestamp(DateTime(2025, 11, 3, 8, 5), now: now);
      expect(text, isNot(contains('\u00b7')));
      expect(text, isNot(contains('|')));
    });
  });

  group('ageCaption', () {
    test('reads naturally at each scale', () {
      expect(ageCaption(DateTime(2025, 11, 19, 8), now: now), 'From today');
      expect(ageCaption(DateTime(2025, 11, 18, 8), now: now), 'From yesterday');
      expect(ageCaption(DateTime(2025, 11, 16, 8), now: now), 'From 3 days ago');
      expect(ageCaption(DateTime(2025, 10, 29, 8), now: now), 'From 3 weeks ago');
      expect(ageCaption(DateTime(2025, 5, 19, 8), now: now), 'From 6 months ago');
      expect(ageCaption(DateTime(2024, 5, 19, 8), now: now), 'From over a year ago');
    });
  });

  group('greetingFor', () {
    test('has no name and follows the time of day', () {
      expect(greetingFor(DateTime(2025, 1, 1, 8)), 'Good morning.');
      expect(greetingFor(DateTime(2025, 1, 1, 14)), 'Good afternoon.');
      expect(greetingFor(DateTime(2025, 1, 1, 19)), 'Good evening.');
      expect(greetingFor(DateTime(2025, 1, 1, 23)), 'Good night.');
      expect(greetingFor(DateTime(2025, 1, 1, 3)), 'Good night.');
    });
  });

  group('stampSentence', () {
    const base = ContextStamp(dayOfWeek: DayOfWeek.mon, timeOfDay: '20:12', utcOffsetMinutes: 0);

    test('a place with weather is one plain sentence', () {
      final stamp = base.copyWith(
        locationName: 'Santo Domingo',
        tempC: 27,
        weatherCondition: WeatherCondition.rain,
      );
      expect(stampSentence(stamp), 'In Santo Domingo, 27 degrees and raining');
    });

    test('a place alone', () {
      expect(stampSentence(base.copyWith(locationName: 'Lisbon')), 'In Lisbon');
    });

    test('nothing to say gives null', () => expect(stampSentence(base), isNull));
  });
}
