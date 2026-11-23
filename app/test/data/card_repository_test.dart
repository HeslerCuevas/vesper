import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper_core/vesper_core.dart';

/// Loads a contract fixture so the repository is tested on the real wire shape.
MemoryCard fixture(String name) => MemoryCard.fromJson(
  jsonDecode(File('../contracts/fixtures/valid/$name.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  late VesperDatabase db;
  late MediaStore media;
  late CardRepository repo;
  final now = DateTime.utc(2026, 11, 23, 16);

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    media = MediaStore(db);
    repo = CardRepository(db, media);
  });
  tearDown(() => db.close());

  Future<MemoryCard> storeWithMedia(MemoryCard card) async {
    final raws = <RawInput>[];
    for (final r in card.rawInputs) {
      if (r.mediaId == null) {
        raws.add(r);
        continue;
      }
      final ref = await media.put(Uint8List.fromList(utf8.encode(r.id)), mime: r.mime!);
      raws.add(r.copyWith(mediaId: ref.id));
    }
    final stored = card.copyWith(rawInputs: raws);
    await repo.upsert(stored);
    return stored;
  }

  group('round-trip', () {
    for (final name in [
      'memory_card.text_divining',
      'memory_card.combo_indexed',
      'memory_card.expiring_local',
    ]) {
      test('$name survives upsert + get unchanged', () async {
        final card = await storeWithMedia(fixture(name));
        expect(await repo.get(card.id), card);
      });
    }

    test('a Brain Dump child keeps its parent link', () async {
      final parent = fixture('memory_card.text_divining').copyWith(
        id: 'card_bd_master',
        rawInputs: [
          const RawInput(id: 'raw_master', kind: Modality.text, order: 0, text: 'master'),
        ],
      );
      await repo.upsert(parent);
      final child = await storeWithMedia(fixture('memory_card.brain_dump_child'));
      expect((await repo.get(child.id))!.brainDumpParentId, 'card_bd_master');
    });

    test('embeddings are stored apart and read back as float32', () async {
      final vector = List<double>.generate(256, (i) => i / 256);
      final card = fixture('memory_card.text_divining').copyWith(
        embedding: Embedding(model: 'm', dims: 256, vector: vector),
      );
      await repo.upsert(card);
      expect((await repo.get(card.id))!.embedding, isNull);
      expect((await repo.embeddingFor(card.id))!.vector, vector);
    });
  });

  test('watchAll emits newest first and re-emits on change', () async {
    final a = fixture('memory_card.text_divining');
    final b = fixture('memory_card.combo_indexed');
    final emissions = <List<String>>[];
    final sub = repo.watchAll().listen((cards) => emissions.add([for (final c in cards) c.id]));
    await storeWithMedia(b);
    await repo.upsert(a);
    await pumpEventQueue();
    await sub.cancel();
    expect(emissions.last, [a.id, b.id]);
    expect(emissions.length, greaterThanOrEqualTo(2));
  });

  test('touch and setPinned reset decay by updating lastInteractedAt', () async {
    final card = fixture('memory_card.text_divining');
    await repo.upsert(card);
    await repo.touch(card.id, now: now);
    expect((await repo.get(card.id))!.lastInteractedAt, now);
    final later = now.add(const Duration(days: 20));
    await repo.setPinned(card.id, pinned: true, now: later);
    final pinned = (await repo.get(card.id))!;
    expect(pinned.isPinned, isTrue);
    expect(pinned.lastInteractedAt, later);
  });

  test('search document is indexed in FTS5', () async {
    await storeWithMedia(fixture('memory_card.combo_indexed'));
    final hits = await db
        .customSelect("SELECT card_id FROM cards_fts WHERE cards_fts MATCH 'emerald OR pricing'")
        .get();
    expect(hits.map((r) => r.read<String>('card_id')), ['card_combo_01']);
  });

  group('deleteExpiredCard (the single deletion path)', () {
    test('refuses a permanent card', () async {
      final card = fixture('memory_card.text_divining');
      await repo.upsert(card);
      await expectLater(
        repo.deleteExpiredCard(card.id, now.add(const Duration(days: 9999))),
        throwsA(isA<PermanentCardDeletionError>()),
      );
      expect(await repo.get(card.id), isNotNull);
    });

    test('refuses a card that has not expired yet', () async {
      final card = fixture('memory_card.expiring_local');
      await repo.upsert(card);
      await expectLater(
        repo.deleteExpiredCard(card.id, card.expiresAt!.subtract(const Duration(seconds: 1))),
        throwsA(isA<CardNotExpiredError>()),
      );
      expect(await repo.get(card.id), isNotNull);
    });

    test('deletes an expired card with its dependents, search row and orphan media', () async {
      final card = await storeWithMedia(
        fixture('memory_card.combo_indexed').copyWith(expiresAt: now),
      );
      final other = fixture('memory_card.text_divining');
      await repo.upsert(other);
      expect(await db.select(db.media).get(), isNotEmpty);

      expect(await repo.deleteExpiredCard(card.id, now), isTrue);
      expect(await repo.get(card.id), isNull);
      expect(await repo.get(other.id), isNotNull);
      expect(await db.select(db.rawInputs).get(), hasLength(other.rawInputs.length));
      expect(await db.select(db.media).get(), isEmpty);
      final fts = await db.customSelect('SELECT card_id FROM cards_fts').get();
      expect(fts.map((r) => r.read<String>('card_id')), [other.id]);
    });

    test('is idempotent: a second call is a no-op', () async {
      final card = fixture('memory_card.expiring_local');
      await repo.upsert(card);
      expect(await repo.deleteExpiredCard(card.id, card.expiresAt!), isTrue);
      expect(await repo.deleteExpiredCard(card.id, card.expiresAt!), isFalse);
    });
  });
}
