import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper_core/vesper_core.dart';

/// NFR-01 / spec 01 Requirement 3.3: committing one new card into a vault of
/// 1,000 cards takes < 50 ms at p95. Measured on a real database file (not
/// in-memory) so journaling and fsync costs are included.
MemoryCard _card(int i, DateTime t) => MemoryCard(
  id: 'bench_$i',
  createdAt: t.add(Duration(minutes: i)),
  lastInteractedAt: t.add(Duration(minutes: i)),
  rawInputs: [
    RawInput(
      id: 'bench_raw_$i',
      kind: Modality.text,
      order: 0,
      text:
          'Capture $i: remember to compare the three apartments near the park before '
          'Friday, and ask Carlos about the pricing page layout idea.',
    ),
  ],
  modalities: const [Modality.text],
  digestion: const Digestion(status: DigestionStatus.divining),
  headline: 'Capture number $i',
  contextStamp: const ContextStamp(
    locationName: 'Santo Domingo',
    weatherCondition: WeatherCondition.rain,
    tempC: 27,
    dayOfWeek: DayOfWeek.tue,
    timeOfDay: '21:14',
    utcOffsetMinutes: -240,
  ),
  topicTags: const ['apartments', 'pricing'],
  entities: const [Entity(type: EntityType.person, name: 'Carlos')],
);

void main() {
  test('p95 insert latency into a 1,000-card vault is under 50 ms', () async {
    final dir = Directory('build/test-tmp/bench-${DateTime.now().microsecondsSinceEpoch}')
      ..createSync(recursive: true);
    final db = VesperDatabase(NativeDatabase(File('${dir.path}/vault.sqlite')));
    final repo = CardRepository(db, MediaStore(db));
    final t = DateTime.utc(2026, 1, 1);
    try {
      await db.transaction(() async {
        for (var i = 0; i < 1000; i++) {
          await repo.upsert(_card(i, t));
        }
      });
      expect(await repo.count(), 1000);

      // Warm up statement caches, then time 60 individual commits.
      for (var i = 1000; i < 1010; i++) {
        await repo.upsert(_card(i, t));
      }
      final samples = <int>[];
      for (var i = 1010; i < 1070; i++) {
        final sw = Stopwatch()..start();
        await repo.upsert(_card(i, t));
        samples.add(sw.elapsedMicroseconds);
      }
      samples.sort();
      final p50 = samples[samples.length ~/ 2] / 1000;
      final p95 = samples[(samples.length * 0.95).floor() - 1] / 1000;
      // ignore: avoid_print
      print(
        'insert latency over 1,000 cards: p50 ${p50.toStringAsFixed(2)} ms, '
        'p95 ${p95.toStringAsFixed(2)} ms',
      );
      expect(p95, lessThan(50));
    } finally {
      await db.close();
      dir.deleteSync(recursive: true);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test(
    'insertCapture (Scribe, card, raw inputs, to-dos and outbox job) p95 is under 50 ms',
    () async {
      final dir = Directory('build/test-tmp/bench-capture-${DateTime.now().microsecondsSinceEpoch}')
        ..createSync(recursive: true);
      final db = VesperDatabase(NativeDatabase(File('${dir.path}/vault.sqlite')));
      final repo = CardRepository(db, MediaStore(db));
      final t = DateTime.utc(2026, 1, 1);
      try {
        await db.transaction(() async {
          for (var i = 0; i < 1000; i++) {
            await repo.upsert(_card(i, t));
          }
        });

        const text =
            'Remember to call Maya tomorrow at 8pm about the venue, then buy oat milk. '
            'Notes are at example.com/plan and the quote is due Friday. Delete this in 2 days.';
        for (var i = 0; i < 10; i++) {
          await repo.insertCapture(const CaptureDraft(text: text), id: 'warm_$i');
        }
        final samples = <int>[];
        for (var i = 0; i < 60; i++) {
          final sw = Stopwatch()..start();
          await repo.insertCapture(const CaptureDraft(text: text), id: 'cap_$i');
          samples.add(sw.elapsedMicroseconds);
        }
        samples.sort();
        final p50 = samples[samples.length ~/ 2] / 1000;
        final p95 = samples[(samples.length * 0.95).floor() - 1] / 1000;
        // ignore: avoid_print
        print(
          'insertCapture latency over 1,000 cards: p50 ${p50.toStringAsFixed(2)} ms, '
          'p95 ${p95.toStringAsFixed(2)} ms',
        );
        expect(p95, lessThan(50));
      } finally {
        await db.close();
        dir.deleteSync(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
