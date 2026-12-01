import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper_core/vesper_core.dart';

/// Requirement 1.3: with 1,000 cards, the first lexical and structured results appear in under
/// 400 ms after the user types, and the semantic re-ranking merges in when the query embedding
/// returns. The 120 ms debounce is part of that 400 ms, so the search itself has 280 ms.
///
/// Measured on a real database file (not in memory), with 512-dimension vectors.
void main() {
  const words = [
    'pricing',
    'models',
    'subscription',
    'tiers',
    'apartment',
    'deposit',
    'lease',
    'budget',
    'dinner',
    'recipe',
    'garlic',
    'noodles',
    'flight',
    'hotel',
    'museum',
    'beach',
    'hike',
    'trail',
    'gym',
    'workout',
    'meeting',
    'roadmap',
    'launch',
    'design',
    'prototype',
    'logo',
    'font',
    'palette',
    'invoice',
    'tax',
    'receipt',
    'doctor',
    'dentist',
    'medicine',
    'book',
    'podcast',
    'article',
    'idea',
    'poem',
    'song',
    'guitar',
    'piano',
    'garden',
    'tomato',
    'basil',
    'rain',
    'storm',
    'sunrise',
    'coffee',
    'tea',
    'bread',
    'market',
    'train',
    'bus',
    'bike',
    'repair',
    'router',
    'laptop',
    'battery',
    'cable',
    'gift',
    'birthday',
    'party',
  ];
  const people = ['Carlos', 'Marisol', 'Teo', 'Ana', 'Dario', 'Lucia'];
  const places = ['Santo Domingo', 'Lisbon', 'Jarabacoa', 'Madrid'];
  const hexes = ['#4B0082', '#006400', '#FFD700', '#808080', '#B22222', '#191970', '#FFFFFF'];

  late Directory dir;
  late VesperDatabase db;
  late ProviderContainer container;

  MemoryCard synthetic(int i, math.Random random, DateTime start) {
    String pick() => words[random.nextInt(words.length)];
    final person = people[random.nextInt(people.length)];
    final body = '${List.generate(14, (_) => pick()).join(' ')} with $person';
    final voice = i % 7 == 0;
    final image = i % 11 == 0;
    final at = start.add(Duration(hours: i * 7));
    final vector = List<double>.generate(512, (_) => random.nextDouble() - 0.5);
    return MemoryCard(
      id: 'syn_$i',
      createdAt: at,
      lastInteractedAt: at,
      rawInputs: [
        RawInput(id: 'syn_${i}_r0', kind: Modality.text, order: 0, text: body),
        if (voice) RawInput(id: 'syn_${i}_r1', kind: Modality.audio, order: 1, durationSec: 20),
        if (image) RawInput(id: 'syn_${i}_r2', kind: Modality.image, order: 2),
      ],
      modalities: [Modality.text, if (voice) Modality.audio, if (image) Modality.image],
      digestion: const Digestion(status: DigestionStatus.indexed),
      headline: '${pick()} ${pick()} ${pick()}',
      summary: List.generate(10, (_) => pick()).join(' '),
      transcriptSegments: voice
          ? [
              TranscriptSegment(
                text: List.generate(8, (_) => pick()).join(' '),
                startSec: 0,
                endSec: 8,
              ),
              TranscriptSegment(
                text: List.generate(8, (_) => pick()).join(' '),
                startSec: 8,
                endSec: 16,
              ),
            ]
          : null,
      contextStamp: ContextStamp(
        locationName: places[random.nextInt(places.length)],
        weatherCondition: WeatherCondition.values[random.nextInt(WeatherCondition.values.length)],
        dayOfWeek: DayOfWeek.values[random.nextInt(7)],
        timeOfDay: '${random.nextInt(24).toString().padLeft(2, '0')}:00',
        utcOffsetMinutes: -240,
      ),
      moodProfile: MoodProfile(primaryVibe: Vibe.values[random.nextInt(Vibe.values.length)]),
      topicTags: [pick(), pick()],
      entities: [Entity(type: EntityType.person, name: person)],
      visualMetadata: image
          ? VisualMetadata(
              hexPalette: [
                hexes[random.nextInt(hexes.length)],
                hexes[random.nextInt(hexes.length)],
              ],
              paletteShares: const [0.6, 0.4],
              layoutTags: const ['receipt'],
            )
          : null,
      embedding: Embedding(model: 'bench', dims: 512, vector: vector),
    );
  }

  setUpAll(() async {
    dir = Directory('build/test-tmp/search-bench-${DateTime.now().microsecondsSinceEpoch}')
      ..createSync(recursive: true);
    db = VesperDatabase(NativeDatabase(File('${dir.path}/vault.sqlite')));
    final seeded = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    final repo = seeded.read(cardRepositoryProvider);
    final random = math.Random(11);
    final start = DateTime.now().toUtc().subtract(const Duration(days: 300));
    await db.transaction(() async {
      for (var i = 0; i < 1000; i++) {
        await repo.upsert(synthetic(i, random, start));
      }
    });
    seeded.dispose();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        // A realistic embedding round trip: 250 ms, returning a vector near card 0.
        queryEmbedderProvider.overrideWithValue((text) async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          final r = math.Random(text.hashCode);
          return Embedding(
            model: 'bench',
            dims: 512,
            vector: List<double>.generate(512, (_) => r.nextDouble() - 0.5),
          );
        }),
      ],
    );
    container.listen(allCardsProvider, (_, _) {});
    container.listen(searchControllerProvider, (_, _) {});
    await container.read(allCardsProvider.future);
  });

  tearDownAll(() async {
    container.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  final queries = [
    'pricing models',
    'voice notes mentioning Carlos',
    'dinner recipe last month',
    'that receipt I saved',
    'dark purple',
    'notes I took at the gym while it was raining',
    'what did Teo say about the deposit?',
    'garlic',
  ];

  test(
    'the first results of a 1,000-card vault appear in under 400 ms, debounce included',
    () async {
      final search = container.read(searchControllerProvider.notifier);
      // Warm up statements, the vocabulary and the matrix.
      for (final q in queries) {
        search.setQuery(q);
        await search.flush();
      }

      final samples = <double>[];
      for (var round = 0; round < 4; round++) {
        for (final q in queries) {
          search.clear();
          search.setQuery(q);
          await search.flush();
          final first = container.read(searchControllerProvider).firstResultsAfter!;
          samples.add(first.inMicroseconds / 1000 + VesperSearchController.debounce.inMilliseconds);
        }
      }
      samples.sort();
      final p50 = samples[samples.length ~/ 2];
      final p95 = samples[(samples.length * 0.95).floor() - 1];
      // ignore: avoid_print
      print(
        'time to first results over 1,000 cards (debounce included): '
        'p50 ${p50.toStringAsFixed(1)} ms, p95 ${p95.toStringAsFixed(1)} ms, '
        'max ${samples.last.toStringAsFixed(1)} ms',
      );
      expect(p95, lessThan(400));
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'semantic results merge in after the embedding returns, without delaying the first ones',
    () async {
      final search = container.read(searchControllerProvider.notifier);
      search.clear();
      search.setQuery('sunrise market'); // not asked before, so its embedding is not memoized
      final started = Stopwatch()..start();
      final run = search.flush();
      // The first results are in state well before the 250 ms embedding is done.
      while (container.read(searchControllerProvider).results.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      final firstAt = started.elapsedMilliseconds;
      expect(container.read(searchControllerProvider).semantic, SemanticStatus.pending);
      await run;
      expect(container.read(searchControllerProvider).semantic, SemanticStatus.merged);
      expect(started.elapsedMilliseconds, greaterThanOrEqualTo(250));
      expect(firstAt, lessThan(250));
    },
  );

  test('exact keyword hits are always in the results (P10)', () async {
    final search = container.read(searchControllerProvider.notifier);
    search.clear();
    search.setQuery('basil');
    await search.flush();
    final results = container.read(searchControllerProvider).results;
    final cards = container.read(allCardsProvider).value!;
    final expected = [
      for (final c in cards)
        if (HardFilters.textOf(c).toLowerCase().contains('basil')) c,
    ];
    // Results are capped, so check that every returned card really has the word and that the
    // best-ranked ones are all keyword hits.
    expect(results, isNotEmpty);
    expect(results.length, lessThanOrEqualTo(VesperSearchController.maxResults));
    final hit = {for (final c in expected) c.id};
    expect(results.take(10).every((r) => hit.contains(r.cardId)), isTrue);
  });
}
