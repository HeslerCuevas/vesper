import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 04, task 1.1: every human-memory pattern of Requirements 2, 3 and 4.
void main() {
  // Monday 30 Nov 2026, 10:00 in Santo Domingo (UTC-4).
  final now = DateTime.utc(2026, 11, 30, 14);
  const offset = Duration(hours: -4);

  const parser = QueryParser(
    vocabulary: QueryVocabulary(
      people: [
        KnownPerson('Carlos'),
        KnownPerson('Marisol Vega', ['Mari']),
        KnownPerson('Teo'),
      ],
      places: ['Santo Domingo', 'Jarabacoa'],
    ),
  );

  QueryPlan parse(String q) => parser.parse(q, now: now, utcOffset: offset);

  /// A local day `[d, d + days)` as UTC instants.
  TimeRange localDays(int y, int m, int d, {int days = 1}) =>
      TimeRange(DateTime.utc(y, m, d, 4), DateTime.utc(y, m, d + days, 4));

  group('time ranges (Requirement 2.1)', () {
    final cases = <String, TimeRange>{
      'yesterday': localDays(2026, 11, 29),
      'today': localDays(2026, 11, 30),
      'the day before yesterday': localDays(2026, 11, 28),
      'last Tuesday': localDays(2026, 11, 24),
      'last Monday': localDays(2026, 11, 23), // today is Monday: a week ago
      'on Friday': localDays(2026, 11, 27),
      'this month': localDays(2026, 11, 1, days: 30),
      'last month': localDays(2026, 10, 1, days: 31),
      'this week': localDays(2026, 11, 30, days: 7),
      'last week': localDays(2026, 11, 23, days: 7),
      'last weekend': localDays(2026, 11, 28, days: 2),
      '3 weeks ago': localDays(2026, 11, 6, days: 7), // 9 Nov, give or take 3 days
      '2 days ago': localDays(2026, 11, 28),
      'a month ago': localDays(2026, 10, 23, days: 15), // 30 Oct, give or take 7 days
      'in October': localDays(2026, 10, 1, days: 31),
      'in december': localDays(2025, 12, 1, days: 31),
      'in November': localDays(2026, 11, 1, days: 30),
      'october 2025': localDays(2025, 10, 1, days: 31),
      'in 2025': localDays(2025, 1, 1, days: 365),
      'this year': localDays(2026, 1, 1, days: 365),
      'recently': localDays(2026, 11, 16, days: 15),
      'past 3 days': localDays(2026, 11, 27, days: 4),
      'last two weeks': localDays(2026, 11, 16, days: 15),
    };
    cases.forEach((phrase, range) {
      test('"$phrase"', () {
        final plan = parse('notes $phrase');
        expect(plan.timeRange, range);
        expect(plan.terms, isEmpty, reason: 'the phrase is consumed');
      });
    });

    test('"last night" is the evening before until 6 am, at night', () {
      final plan = parse('what I wrote last night');
      expect(
        plan.timeRange,
        TimeRange(DateTime.utc(2026, 11, 29, 22), DateTime.utc(2026, 11, 30, 10)),
      );
      expect(plan.dayParts, {DayPart.night});
    });

    test('"this morning" is today, in the morning', () {
      final plan = parse('this morning');
      expect(plan.timeRange, localDays(2026, 11, 30));
      expect(plan.dayParts, {DayPart.morning});
    });

    test('the same query gives the same range on any device clock offset', () {
      final utc = parser.parse('yesterday', now: now);
      expect(utc.timeRange, TimeRange(DateTime.utc(2026, 11, 29), DateTime.utc(2026, 11, 30)));
    });

    test('a month name without "in" is just a word', () {
      expect(parse('march madness').timeRange, isNull);
      expect(parse('may be later').timeRange, isNull);
    });
  });

  group('modality (Requirement 2.3)', () {
    final cases = <String, Modality>{
      'voice notes': Modality.audio,
      'voice memos': Modality.audio,
      'recordings': Modality.audio,
      'screenshots': Modality.image,
      'photos': Modality.image,
      'links': Modality.url,
      'articles': Modality.url,
      'written notes': Modality.text,
    };
    cases.forEach((phrase, modality) {
      test('"$phrase"', () {
        final plan = parse(phrase);
        expect(plan.modalities, {modality});
        expect(plan.terms, isEmpty);
      });
    });

    test('plain "notes" is not a filter', () {
      final plan = parse('notes about pricing');
      expect(plan.modalities, isEmpty);
      expect(plan.terms, ['pricing']);
    });
  });

  group('context (Requirement 2.2)', () {
    test('weather: "while it was raining"', () {
      final plan = parse('notes I took at the gym while it was raining');
      expect(plan.weather, {
        WeatherCondition.rain,
        WeatherCondition.drizzle,
        WeatherCondition.thunderstorm,
      });
      expect(plan.terms, ['gym']);
    });

    final weather = <String, WeatherCondition>{
      'a rainy day': WeatherCondition.rain,
      'sunny': WeatherCondition.clear,
      'overcast': WeatherCondition.cloudy,
      'when it snowed': WeatherCondition.snow,
      'foggy': WeatherCondition.fog,
    };
    weather.forEach((phrase, condition) {
      test('weather: "$phrase"', () => expect(parse(phrase).weather, contains(condition)));
    });

    test(
      '"shower thoughts" is not weather',
      () => expect(parse('shower thoughts').weather, isEmpty),
    );

    final dayParts = <String, DayPart>{
      'at night': DayPart.night,
      'in the morning': DayPart.morning,
      'afternoon': DayPart.afternoon,
      'evening': DayPart.evening,
      'on the weekend': DayPart.weekend,
    };
    dayParts.forEach((phrase, part) {
      test('day part: "$phrase"', () {
        final plan = parse(phrase);
        expect(plan.dayParts, {part});
        expect(plan.terms, isEmpty);
      });
    });

    test('a place present in the vault is a place, not text', () {
      final plan = parse('ideas in Jarabacoa');
      expect(plan.places, ['Jarabacoa']);
      expect(plan.terms, ['ideas']);
    });

    test('a place not in the vault stays as text', () {
      final plan = parse('ideas in Lisbon');
      expect(plan.places, isEmpty);
      expect(plan.terms, ['ideas', 'lisbon']);
    });
  });

  group('people (Requirement 2.3)', () {
    test('a name from the vault is a hard filter', () {
      final plan = parse('voice notes mentioning Carlos');
      expect(plan.people, ['Carlos']);
      expect(plan.modalities, {Modality.audio});
      expect(plan.terms, isEmpty);
    });

    test('possessives and case', () {
      expect(parse("CARLOS's number").people, ['Carlos']);
    });

    test('an alias and a first name resolve to the canonical name', () {
      expect(parse('what did Mari say').people, ['Marisol Vega']);
      expect(parse('notes with Marisol').people, ['Marisol Vega']);
    });

    test('an unknown name is plain text', () {
      final plan = parse('call with Dario');
      expect(plan.people, isEmpty);
      expect(plan.terms, ['call', 'dario']);
    });
  });

  group('mood and vibe (Requirement 3.1)', () {
    final cases = <String, Vibe>{
      'things that inspired me': Vibe.inspired,
      'funny stuff': Vibe.funny,
      'rants when I was stressed': Vibe.stressed,
      'lol': Vibe.funny,
      'calming': Vibe.calm,
      'frustrated': Vibe.frustrated,
    };
    cases.forEach((phrase, vibe) {
      test('"$phrase"', () {
        final plan = parse(phrase);
        expect(plan.moods, contains(vibe));
        expect(plan.terms, isEmpty);
      });
    });
  });

  group('color and layout (Requirement 4.1)', () {
    test('"that dark purple website"', () {
      final plan = parse('that dark purple website');
      expect(plan.colors.map((c) => c.label), ['dark purple']);
      expect(plan.terms, ['website']);
      // Darker than the plain lexicon purple, same hue family.
      final purple = ColorQuery.target('purple')!;
      expect(plan.colors.single.lab.l, lessThan(purple.lab.l));
    });

    test('lexicon entries beat modifier + base', () {
      expect(parse('emerald green').colors.map((c) => c.label), ['emerald green']);
      expect(parse('light blue').colors.map((c) => c.label), ['light blue']);
      expect(parse('deep pink').colors.map((c) => c.label), ['deep pink']);
    });

    test('modifiers on a base color', () {
      expect(parse('pale lavender').colors.single.label, 'pale lavender');
      expect(parse('neon green').colors.single.label, 'neon green');
      expect(parse('dark navy').colors.single.label, 'dark navy');
    });

    test('grey reads as gray', () {
      expect(parse('slate grey').colors.map((c) => c.label), ['slate gray']);
    });

    test('two colors', () {
      expect(parse('red and gold').colors.map((c) => c.label), ['red', 'gold']);
    });

    test('words that are colors only sometimes stay words', () {
      expect(parse('snow day').colors, isEmpty);
      expect(parse('trip to peru').colors, isEmpty);
    });

    final layouts = <String, String>{
      'that receipt': 'receipt',
      'boarding pass': 'boarding pass',
      'pricing table': 'pricing table',
      'a chart': 'chart',
      'the menu': 'menu',
      'flyer': 'flyer',
      'mockups': 'mockup',
      'sidebar on the right': 'on the right',
    };
    layouts.forEach((phrase, label) {
      test('layout: "$phrase"', () => expect(parse(phrase).layoutTags, contains(label)));
    });
  });

  group('mixed queries (Requirement 2.4) and the SRS samples', () {
    test('"that receipt I saved last Tuesday"', () {
      final plan = parse('that receipt I saved last Tuesday');
      expect(plan.timeRange, localDays(2026, 11, 24));
      expect(plan.layoutTags, ['receipt']);
      expect(plan.terms, isEmpty);
      expect(plan.isQuestion, isFalse);
    });

    test('"ideas about pricing models"', () {
      final plan = parse('ideas about pricing models');
      expect(plan.terms, ['ideas', 'pricing', 'models']);
      expect(plan.filters, isEmpty);
    });

    test('"What are all the restaurant recommendations I saved this month?"', () {
      final plan = parse('What are all the restaurant recommendations I saved this month?');
      expect(plan.isQuestion, isTrue);
      expect(plan.timeRange, localDays(2026, 11, 1, days: 30));
      expect(plan.terms, ['restaurant', 'recommendations']);
    });

    test('filters come out in a fixed order, with plain labels and no punctuation chains', () {
      final plan = parse('voice notes mentioning Carlos last week');
      expect(plan.filters.map((f) => f.key), ['time:Last week', 'modality:audio', 'person:Carlos']);
      expect(plan.filters.map((f) => f.label), ['Last week', 'Voice notes', 'Carlos']);
    });

    test('removing a chip drops the filter and keeps it dropped', () {
      final plan = parse('voice notes mentioning Carlos').without('modality:audio');
      expect(plan.modalities, isEmpty);
      expect(plan.people, ['Carlos']);
      expect(plan.dismissed, {'modality:audio'});
    });

    test('vibe and color chips add to the plan without duplicating', () {
      final plan = parse('pricing').withExtras(
        moods: {Vibe.calm},
        colors: [ColorQuery.target('teal')!, ColorQuery.target('teal')!],
      );
      expect(plan.moods, {Vibe.calm});
      expect(plan.colors.map((c) => c.label), ['teal']);
    });

    test('an empty or filler-only query is an empty plan', () {
      expect(parse('').isEmpty, isTrue);
      expect(parse('  the   of ').isEmpty, isTrue);
    });
  });

  group('isQuestion (Requirement 6.1)', () {
    final yes = [
      'Where did I park?',
      'what did carlos say about the deposit',
      'list all my restaurant ideas',
      'show me every pricing idea I had',
      'Who is Teo',
      'is the deposit refundable',
    ];
    final no = ['carlos', 'pricing models', 'who', 'how', 'the room is cold', '?', ''];
    for (final q in yes) {
      test('question: "$q"', () => expect(QueryParser.isQuestion(q), isTrue));
    }
    for (final q in no) {
      test('not a question: "$q"', () => expect(QueryParser.isQuestion(q), isFalse));
    }
  });

  group('robustness', () {
    test('regex metacharacters and unicode never throw', () {
      for (final q in ['(', '[a-', r'\', 'a|b', '*', '.*', '日本語', 'café ☕', "'; DROP TABLE", '"']) {
        expect(() => parse(q), returnsNormally, reason: q);
      }
    });

    test('a vocabulary name with regex characters is matched literally', () {
      const odd = QueryParser(
        vocabulary: QueryVocabulary(people: [KnownPerson('T. Alvarez'), KnownPerson('A+B (Dr)')]),
      );
      expect(odd.parse('notes from t. alvarez', now: now).people, ['T. Alvarez']);
      expect(odd.parse('what about a+b (dr)', now: now).people, ['A+B (Dr)']);
    });
  });
}
