import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/db/vesper_database.dart';

VesperDatabase _memoryDb() => VesperDatabase(NativeDatabase.memory());

final _t = DateTime.utc(2026, 11, 23, 12);

CardsCompanion _card(String id) => CardsCompanion.insert(
  id: id,
  createdAt: _t,
  lastInteractedAt: _t,
  digestionStatus: 'indexed',
  digestionMode: 'local',
  modalities: const ['text'],
  contextStamp: const {'dayOfWeek': 'mon', 'timeOfDay': '12:00', 'utcOffsetMinutes': -240},
  derived: const {},
);

ThreadsCompanion _thread(String id, String a, String b, {String type = 'semantic_link'}) =>
    ThreadsCompanion.insert(
      id: id,
      aId: a,
      bId: b,
      sourceCardId: a,
      type: type,
      confidence: 0.9,
      createdAt: _t,
    );

void main() {
  late VesperDatabase db;
  setUp(() => db = _memoryDb());
  tearDown(() => db.close());

  test('creates every table plus the FTS5 index and foreign keys are on', () async {
    final names = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type IN ('table')")
        .map((r) => r.read<String>('name'))
        .get();
    expect(
      names,
      containsAll(<String>[
        'cards',
        'raw_inputs',
        'media',
        'embeddings',
        'threads',
        'action_items',
        'micro_steps',
        'dossiers',
        'dossier_mentions',
        'notifications',
        'settings',
        'cards_fts',
      ]),
    );
    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.read<int>('foreign_keys'), 1);
  });

  test('FTS5 prefix search with bm25 and snippet works on the native build', () async {
    await db.customStatement(
      "INSERT INTO cards_fts (card_id, headline, body) VALUES ('c1', 'Dark purple pricing page', 'three tiers')",
    );
    final hit = await db
        .customSelect(
          "SELECT card_id, snippet(cards_fts, 1, '[', ']', '…', 4) AS s "
          "FROM cards_fts WHERE cards_fts MATCH 'purp*' ORDER BY bm25(cards_fts)",
        )
        .getSingle();
    expect(hit.read<String>('card_id'), 'c1');
    expect(hit.read<String>('s'), contains('[purple]'));
  });

  test('threads reject self-links and duplicate edges', () async {
    await db.into(db.cards).insert(_card('a'));
    await db.into(db.cards).insert(_card('b'));
    await db.into(db.threads).insert(_thread('t1', 'a', 'b'));
    await expectLater(db.into(db.threads).insert(_thread('t2', 'a', 'a')), throwsA(anything));
    await expectLater(db.into(db.threads).insert(_thread('t3', 'b', 'a')), throwsA(anything));
    await expectLater(db.into(db.threads).insert(_thread('t4', 'a', 'b')), throwsA(anything));
    // Same pair, different relationship type is allowed.
    await db.into(db.threads).insert(_thread('t5', 'a', 'b', type: 'contradiction'));
    expect(await db.select(db.threads).get(), hasLength(2));
  });

  test('deleting a card cascades to its dependents', () async {
    await db.into(db.cards).insert(_card('a'));
    await db.into(db.cards).insert(_card('b'));
    await db
        .into(db.rawInputs)
        .insert(RawInputsCompanion.insert(id: 'r1', cardId: 'a', kind: 'text', ord: 0));
    await db.into(db.threads).insert(_thread('t1', 'a', 'b'));
    await db
        .into(db.actionItems)
        .insert(
          ActionItemsCompanion.insert(
            id: 'i1',
            sourceCardId: 'a',
            title: 'Reply',
            status: 'open',
            origin: 'scribe',
            appliedCommandIds: const [],
            createdAt: _t,
            updatedAt: _t,
          ),
        );
    await (db.delete(db.cards)..where((c) => c.id.equals('a'))).go();
    expect(await db.select(db.rawInputs).get(), isEmpty);
    expect(await db.select(db.threads).get(), isEmpty);
    expect(await db.select(db.actionItems).get(), isEmpty);
    expect(await db.select(db.cards).get(), hasLength(1));
  });

  test('instants round-trip at microsecond precision', () async {
    final precise = DateTime.utc(2024, 2, 29, 23, 59, 59, 999, 999);
    await db.into(db.cards).insert(_card('a').copyWith(expiresAt: Value(precise)));
    final row = await db.select(db.cards).getSingle();
    expect(row.expiresAt, precise);
    expect(row.expiresAt!.isUtc, isTrue);
  });
}
