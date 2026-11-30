import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 04, task 1.3 (mood synonyms, layout Jaccard) and the structured ranker.
void main() {
  final created = DateTime.utc(2026, 11, 20, 14);
  const parser = QueryParser();
  final now = DateTime.utc(2026, 11, 30, 14);

  MemoryCard card(
    String id, {
    DateTime? at,
    String? headline,
    List<String> palette = const [],
    List<double>? shares,
    List<String> layout = const [],
    Vibe? vibe,
    List<Vibe> vibeTags = const [],
    WeatherCondition? weather,
    String time = '14:00',
    DayOfWeek day = DayOfWeek.mon,
    String? place,
    List<Modality> modalities = const [Modality.text],
    String? text,
    List<Entity> entities = const [],
  }) => MemoryCard(
    id: id,
    createdAt: at ?? created,
    lastInteractedAt: at ?? created,
    rawInputs: [
      for (final (i, m) in modalities.indexed)
        RawInput(id: '${id}_r$i', kind: m, order: i, text: m == Modality.text ? text : null),
    ],
    modalities: modalities,
    digestion: const Digestion(status: DigestionStatus.indexed),
    headline: headline,
    contextStamp: ContextStamp(
      locationName: place,
      weatherCondition: weather,
      dayOfWeek: day,
      timeOfDay: time,
      utcOffsetMinutes: -240,
    ),
    moodProfile: vibe == null ? null : MoodProfile(primaryVibe: vibe, tags: vibeTags),
    visualMetadata: palette.isEmpty && layout.isEmpty
        ? null
        : VisualMetadata(hexPalette: palette, paletteShares: shares, layoutTags: layout),
    entities: entities,
  );

  QueryPlan plan(String q) => parser.parse(q, now: now);

  group('layout Jaccard', () {
    test('identical, disjoint and partial overlap', () {
      expect(LayoutScoring.jaccard(['receipt'], ['receipt']), 1);
      expect(LayoutScoring.jaccard(['receipt'], ['map']), 0);
      expect(LayoutScoring.jaccard(['pricing table'], ['table']), closeTo(0.5, 1e-9));
      expect(
        LayoutScoring.jaccard(['boarding pass'], ['Boarding-Pass', 'barcode']),
        closeTo(2 / 3, 1e-9),
      );
    });

    test('empty sets score 0 and the measure is symmetric', () {
      expect(LayoutScoring.jaccard(const [], ['receipt']), 0);
      expect(LayoutScoring.jaccard(['receipt'], const []), 0);
      expect(
        LayoutScoring.jaccard(['a b', 'c'], ['b', 'd']),
        LayoutScoring.jaccard(['b', 'd'], ['a b', 'c']),
      );
    });
  });

  group('mood', () {
    test('1 for the primary vibe, 0.6 for a tag, 0 otherwise', () {
      const mood = MoodProfile(primaryVibe: Vibe.inspired, tags: [Vibe.curious]);
      expect(MoodScoring.score({Vibe.inspired}, mood), 1);
      expect(MoodScoring.score({Vibe.curious}, mood), 0.6);
      expect(MoodScoring.score({Vibe.calm}, mood), 0);
      expect(MoodScoring.score({Vibe.inspired, Vibe.curious}, mood), 1);
      expect(MoodScoring.score({Vibe.inspired}, null), 0);
    });

    test('every vibe has at least one synonym that maps back to it', () {
      for (final vibe in Vibe.values) {
        expect(MoodSynonyms.vibeFor(vibe.name), vibe, reason: vibe.name);
      }
    });
  });

  group('day parts', () {
    ContextStamp stamp(String time, DayOfWeek d) =>
        ContextStamp(dayOfWeek: d, timeOfDay: time, utcOffsetMinutes: 0);

    test('boundaries', () {
      expect(DayPartScoring.matches(DayPart.morning, stamp('05:00', DayOfWeek.mon)), isTrue);
      expect(DayPartScoring.matches(DayPart.morning, stamp('12:00', DayOfWeek.mon)), isFalse);
      expect(DayPartScoring.matches(DayPart.afternoon, stamp('12:00', DayOfWeek.mon)), isTrue);
      expect(DayPartScoring.matches(DayPart.evening, stamp('17:00', DayOfWeek.mon)), isTrue);
      expect(DayPartScoring.matches(DayPart.night, stamp('22:00', DayOfWeek.mon)), isTrue);
      expect(DayPartScoring.matches(DayPart.night, stamp('04:59', DayOfWeek.mon)), isTrue);
      expect(DayPartScoring.matches(DayPart.night, stamp('05:00', DayOfWeek.mon)), isFalse);
      expect(DayPartScoring.matches(DayPart.weekend, stamp('10:00', DayOfWeek.sat)), isTrue);
      expect(DayPartScoring.matches(DayPart.weekend, stamp('10:00', DayOfWeek.fri)), isFalse);
      expect(DayPartScoring.matches(DayPart.night, stamp('??', DayOfWeek.mon)), isFalse);
    });
  });

  group('structured ranking', () {
    final purpleSite = card('purple', palette: ['#2E1A47', '#FFFFFF'], shares: [0.7, 0.3]);
    final greenSite = card('green', palette: ['#0B6623', '#FFFFFF'], shares: [0.7, 0.3]);
    final plain = card('plain');

    test(
      '"dark purple" ranks the purple screenshot first and leaves cards without a palette out',
      () {
        final ranked = StructuredScorer.rank(plan('dark purple website'), [
          plain,
          greenSite,
          purpleSite,
        ]);
        expect(ranked.first.card.id, 'purple');
        expect(ranked.map((s) => s.card.id), isNot(contains('plain')));
        for (final s in ranked) {
          expect(s.score, inInclusiveRange(0.0, 1.0));
        }
      },
    );

    test('a plan with no soft signals ranks nothing', () {
      expect(StructuredScorer.rank(plan('pricing models'), [purpleSite]), isEmpty);
    });

    test('mood: primary vibe beats a tag', () {
      final primary = card('p', vibe: Vibe.inspired);
      final tagged = card('t', vibe: Vibe.calm, vibeTags: [Vibe.inspired]);
      final ranked = StructuredScorer.rank(plan('things that inspired me'), [
        tagged,
        primary,
        plain,
      ]);
      expect(ranked.map((s) => s.card.id), ['p', 't']);
    });

    test('weather and place are exact, and combine as a mean', () {
      final both = card('both', weather: WeatherCondition.rain, place: 'Jarabacoa');
      final onlyRain = card('rain', weather: WeatherCondition.drizzle);
      const vocab = QueryVocabulary(places: ['Jarabacoa']);
      final p = const QueryParser(vocabulary: vocab).parse('rainy Jarabacoa', now: now);
      final ranked = StructuredScorer.rank(p, [onlyRain, both, plain]);
      expect(ranked.map((s) => s.card.id), ['both', 'rain']);
      expect(ranked.first.score, 1);
      expect(ranked.last.score, closeTo(0.5, 1e-9));
    });

    test('hard filters apply to the structured ranking too', () {
      final old = card('old', vibe: Vibe.inspired, at: DateTime.utc(2026, 5, 1));
      final fresh = card('fresh', vibe: Vibe.inspired, at: DateTime.utc(2026, 11, 29, 20));
      final ranked = StructuredScorer.rank(plan('inspired yesterday'), [old, fresh]);
      expect(ranked.map((s) => s.card.id), ['fresh']);
    });

    test('ties break newest first, then by id', () {
      final a = card('a', vibe: Vibe.calm, at: DateTime.utc(2026, 11, 1));
      final b = card('b', vibe: Vibe.calm, at: DateTime.utc(2026, 11, 2));
      final c = card('c', vibe: Vibe.calm, at: DateTime.utc(2026, 11, 2));
      final ranked = StructuredScorer.rank(plan('calm'), [a, c, b]);
      expect(ranked.map((s) => s.card.id), ['b', 'c', 'a']);
    });
  });

  group('hard filters', () {
    final voice = card('voice', modalities: [Modality.audio], text: null);
    final note = card('note', text: 'Lunch with Carlos on Friday');
    final carlosEntity = card(
      'ent',
      modalities: [Modality.audio],
      entities: [const Entity(type: EntityType.person, name: 'Carlos Mendez')],
    );

    test('modality matches any input kind', () {
      final p = plan('voice notes');
      expect(HardFilters.filter([voice, note, carlosEntity], p).map((c) => c.id).toSet(), {
        'voice',
        'ent',
      });
    });

    test('a person is found in text or entities, on word boundaries', () {
      expect(HardFilters.mentions(note, 'Carlos'), isTrue);
      expect(HardFilters.mentions(carlosEntity, 'Carlos Mendez'), isTrue);
      expect(HardFilters.mentions(carlosEntity, 'Carlos'), isTrue);
      expect(HardFilters.mentions(card('x', text: 'Carlosville'), 'Carlos'), isFalse);
      expect(HardFilters.mentions(voice, 'Carlos'), isFalse);
    });

    test('every filter must hold', () {
      const vocab = QueryVocabulary(people: [KnownPerson('Carlos')]);
      final p = const QueryParser(vocabulary: vocab)
          .parse('voice notes mentioning Carlos', now: now);
      expect(HardFilters.filter([voice, note, carlosEntity], p).map((c) => c.id), ['ent']);
    });

    test('time range is half open', () {
      final p = plan('yesterday');
      final range = p.timeRange!;
      final atStart = card('start', at: range.start);
      final atEnd = card('end', at: range.end);
      expect(HardFilters.accepts(atStart, p), isTrue);
      expect(HardFilters.accepts(atEnd, p), isFalse);
    });
  });

  group('vocabulary from cards', () {
    test('reads people and places once, case-insensitively', () {
      final vocab = QueryVocabulary.fromCards(
        [
          card(
            '1',
            place: 'Lisbon',
            entities: [const Entity(type: EntityType.person, name: 'Teo')],
          ),
          card(
            '2',
            place: 'lisbon',
            entities: [const Entity(type: EntityType.person, name: 'teo')],
          ),
        ],
        dossiers: [
          const KnownPerson('Teo', ['Teodoro']),
        ],
      );
      expect(vocab.people.map((p) => p.name), ['Teo']);
      expect(vocab.people.single.aliases, ['Teodoro']);
      expect(vocab.places, ['Lisbon']);
    });
  });
}
