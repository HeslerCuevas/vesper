import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/stream/digestion_watcher.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

void main() {
  test('the chime hook fires once when a card goes from divining to indexed', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final repo = CardRepository(db, MediaStore(db));
    final heard = <String>[];
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        indexedHookProvider.overrideWithValue((card) => heard.add(card.id)),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(allCardsProvider, (_, _) {});
    addTearDown(sub.close);
    container.read(digestionWatcherProvider);

    final created = DateTime.utc(2026, 11, 24, 12);
    final waiting = makeCard(
      'w1',
      createdAt: created,
      text: 'Waiting',
    ).copyWith(digestion: const Digestion(status: DigestionStatus.divining));
    final filed = makeCard('f1', createdAt: created, text: 'Already filed');

    Future<void> let() => Future<void>.delayed(const Duration(milliseconds: 80));

    await repo.upsert(filed);
    await repo.upsert(waiting);
    await let();
    expect(heard, isEmpty, reason: 'an already indexed card is not news');

    await repo.upsert(
      waiting.copyWith(
        headline: 'Filed now',
        digestion: const Digestion(status: DigestionStatus.indexed),
      ),
    );
    await let();
    expect(heard, ['w1']);

    // Edits to an indexed card do not chime again.
    await repo.upsert(
      waiting.copyWith(
        headline: 'Edited',
        digestion: const Digestion(status: DigestionStatus.indexed),
      ),
    );
    await let();
    expect(heard, ['w1']);
  });

  test('a card that fails digestion does not chime', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final repo = CardRepository(db, MediaStore(db));
    final heard = <String>[];
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        indexedHookProvider.overrideWithValue((card) => heard.add(card.id)),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(allCardsProvider, (_, _) {});
    addTearDown(sub.close);
    container.read(digestionWatcherProvider);

    final card = makeCard('x1', createdAt: DateTime.utc(2026, 11, 24, 12), text: 'Hmm');
    await repo.upsert(card.copyWith(digestion: const Digestion(status: DigestionStatus.divining)));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await repo.upsert(card.copyWith(digestion: const Digestion(status: DigestionStatus.failed)));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(heard, isEmpty);
  });
}
