import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/digest_applier.dart';
import 'package:vesper/data/dossiers/dossier_service.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/threads/contradiction_ingest.dart';
import 'package:vesper/data/threads/memory_connector.dart';
import 'package:vesper/data/threads/thread_weaver.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/card_factory.dart';

/// Spec 04 tasks 8.1 and 8.3: dossiers are built after each digestion, and can be renamed and
/// merged.
void main() {
  late VesperDatabase db;
  late CardRepository cards;
  late DossierService service;
  final t0 = DateTime.utc(2026, 11, 1, 12);
  final now = DateTime.utc(2026, 11, 30, 12);

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    cards = CardRepository(db, MediaStore(db));
    service = DossierService(db);
  });
  tearDown(() => db.close());

  Future<MemoryCard> store(String id, List<String> people, {int day = 0, String? text}) async {
    final card =
        makeCard(
          id,
          createdAt: t0.add(Duration(days: day)),
          headline: 'Card $id',
          text: text ?? 'Text of $id',
        ).copyWith(
          entities: [for (final p in people) Entity(type: EntityType.person, name: p)],
        );
    await cards.upsert(card);
    return card;
  }

  Future<void> rebuild(MemoryCard card, [OracleResult oracle = const OracleResult()]) =>
      withClock(Clock.fixed(now), () => service.rebuild(card, oracle));

  Future<List<PersonDossier>> dossiers() => service.load();

  group('creating and updating', () {
    test('a person in one memory has no dossier, in two memories they do', () async {
      final first = await store('c1', ['Marisol Vega']);
      await rebuild(first);
      expect(await dossiers(), isEmpty);

      final second = await store('c2', ['marisol vega'], day: 2);
      await rebuild(second);
      final all = await dossiers();
      expect(all, hasLength(1));
      expect(all.single.name, 'Marisol Vega');
      expect(all.single.mentionedInCardIds, ['c1', 'c2']);
      expect(all.single.lastUpdatedAt, now);
    });

    test(
      'aliases: a title, a bare first name, and an existing alias all land on one person',
      () async {
        await store('c1', ['Dr. Marisol Vega']);
        await store('c2', ['Marisol Vega'], day: 1);
        final third = await store('c3', ['Marisol'], day: 2);
        await rebuild(third);
        final d = (await dossiers()).single;
        expect(d.mentionedInCardIds, ['c1', 'c2', 'c3']);
        expect(d.aliases, ['Marisol']);
      },
    );

    test('two people with the same first name are not merged by a bare first name', () async {
      await store('c1', ['Carlos Perez']);
      await store('c2', ['Carlos Perez'], day: 1);
      await store('c3', ['Carlos Gomez'], day: 2);
      await store('c4', ['Carlos Gomez'], day: 3);
      final bare = await store('c5', ['Carlos'], day: 4);
      await rebuild(bare);
      final all = await dossiers();
      expect(all.map((d) => d.name).toSet(), {'Carlos Perez', 'Carlos Gomez'});
      for (final d in all) {
        expect(d.mentionedInCardIds, isNot(contains('c5')));
      }
    });

    test('rebuilding again changes nothing', () async {
      await store('c1', ['Teo Alvarez']);
      final second = await store('c2', ['Teo Alvarez'], day: 1);
      await rebuild(second);
      final once = await dossiers();
      await rebuild(second);
      await rebuild(second);
      final again = await dossiers();
      String shape(List<PersonDossier> ds) =>
          [for (final d in ds) '${d.id}:${d.mentionedInCardIds.join(',')}:${d.lastUpdatedAt}']
              .join('|');
      expect(shape(again), shape(once));
    });

    test('a deleted card leaves the dossier, which is kept', () async {
      await store('c1', ['Teo Alvarez']);
      final second = await store('c2', ['Teo Alvarez'], day: 1);
      await rebuild(second);
      await (db.delete(db.cards)..where((c) => c.id.equals('c1'))).go();
      final d = (await dossiers()).single;
      expect(d.mentionedInCardIds, ['c2']);
    });
  });

  group('traits', () {
    test('the Oracle\'s traits are stored with the card they came from, once', () async {
      await store('c1', ['Marisol Vega']);
      final second = await store('c2', ['Marisol Vega'], day: 1);
      const oracle = OracleResult(
        dossierTraits: [OracleTrait(personName: 'Marisol', text: 'Prefers morning calls')],
      );
      await rebuild(second, oracle);
      await rebuild(second, oracle);
      final traits = (await dossiers()).single.aggregatedTraits;
      expect(traits, hasLength(1));
      expect(traits.single.text, 'Prefers morning calls');
      expect(traits.single.sourceCardId, 'c2');
    });

    test('a trait for someone without a dossier is dropped', () async {
      final only = await store('c1', ['Marisol Vega']);
      await rebuild(
        only,
        const OracleResult(
          dossierTraits: [OracleTrait(personName: 'Marisol Vega', text: 'Tall')],
        ),
      );
      expect(await dossiers(), isEmpty);
    });
  });

  group('what was there before', () {
    test('a seeded dossier keeps its mentions and traits when a digestion runs', () async {
      await store('c1', ['Teo']);
      await store('c2', []);
      final third = await store('c3', ['Teo Alvarez'], day: 2);
      await db
          .into(db.dossiers)
          .insert(
            DossiersCompanion.insert(
              id: 'dossier_teo',
              name: 'Teo Alvarez',
              aliases: const ['Teo'],
              traits: '[{"text":"Plays the cello","sourceCardId":"c2"}]',
              openActionItemIds: const [],
              lastUpdatedAt: t0,
            ),
          );
      for (final c in ['c1', 'c2']) {
        await db
            .into(db.dossierMentions)
            .insert(DossierMentionsCompanion.insert(dossierId: 'dossier_teo', cardId: c));
      }
      await rebuild(third);
      final d = (await dossiers()).single;
      expect(d.id, 'dossier_teo');
      expect(d.mentionedInCardIds.toSet(), {'c1', 'c2', 'c3'}, reason: 'c2 was a seeded mention');
      expect(d.aggregatedTraits.single.text, 'Plays the cello');
    });
  });

  group('open action items', () {
    test('join by the source card and by the person\'s name in the title', () async {
      await store('c1', ['Marisol Vega']);
      final second = await store('c2', ['Marisol Vega'], day: 1);
      await store('c3', [], day: 2);
      Future<void> item(String id, String card, String title, {String status = 'open'}) => db
          .into(db.actionItems)
          .insert(
            ActionItemsCompanion.insert(
              id: id,
              sourceCardId: card,
              title: title,
              status: status,
              origin: 'scribe',
              appliedCommandIds: const [],
              createdAt: t0,
              updatedAt: t0,
            ),
          );
      await item('a1', 'c1', 'Send the draft');
      await item('a2', 'c3', 'Call Marisol about the deck');
      await item('a3', 'c3', 'Buy tea');
      await item('a4', 'c1', 'Done already', status: 'completed');
      await rebuild(second);
      expect((await dossiers()).single.openActionItemIds.toSet(), {'a1', 'a2'});
    });
  });

  group('rename and merge (Requirement 12.4)', () {
    Future<void> twoPeople() async {
      await store('c1', ['Marisol Vega']);
      await store('c2', ['Marisol Vega'], day: 1);
      await store('c3', ['Mari']);
      final last = await store('c4', ['Mari'], day: 3);
      await rebuild(last);
    }

    test('rename keeps the old name as an alias, so the next mention still lands here', () async {
      await twoPeople();
      final d = (await dossiers()).firstWhere((d) => d.name == 'Marisol Vega');
      await withClock(Clock.fixed(now), () => service.rename(d.id, '  Mari V.  '));
      final renamed = (await dossiers()).firstWhere((x) => x.id == d.id);
      expect(renamed.name, 'Mari V.');
      expect(renamed.aliases, contains('Marisol Vega'));

      final next = await store('c5', ['Marisol Vega'], day: 4);
      await rebuild(next);
      expect((await dossiers()).firstWhere((x) => x.id == d.id).mentionedInCardIds, contains('c5'));
    });

    test('an empty name is ignored', () async {
      await twoPeople();
      final d = (await dossiers()).first;
      await service.rename(d.id, '   ');
      expect((await dossiers()).firstWhere((x) => x.id == d.id).name, d.name);
    });

    test('merge keeps one dossier with both people\'s cards, and no card is touched', () async {
      await twoPeople();
      final all = await dossiers();
      expect(all, hasLength(2));
      final keep = all.firstWhere((d) => d.name == 'Marisol Vega');
      final absorb = all.firstWhere((d) => d.name == 'Mari');
      await withClock(Clock.fixed(now), () => service.merge(keep.id, absorb.id));
      final merged = await dossiers();
      expect(merged, hasLength(1));
      expect(merged.single.id, keep.id);
      expect(merged.single.aliases, contains('Mari'));
      expect(merged.single.mentionedInCardIds.toSet(), {'c1', 'c2', 'c3', 'c4'});
      expect(await cards.count(), 4);

      // A later mention of the absorbed name goes to the surviving dossier, not a new one.
      final next = await store('c6', ['Mari'], day: 5);
      await rebuild(next);
      final after = await dossiers();
      expect(after, hasLength(1));
      expect(after.single.mentionedInCardIds, contains('c6'));
    });

    test('merging a dossier into itself does nothing', () async {
      await twoPeople();
      final d = (await dossiers()).first;
      await service.merge(d.id, d.id);
      expect(await dossiers(), hasLength(2));
    });
  });

  group('wired into the digest applier', () {
    test('a digestion that completes a second mention creates the dossier and its trait', () async {
      await store('c1', ['Marisol Vega']);
      await store('c2', ['Marisol Vega'], day: 1);
      final applier = DigestApplier(
        db: db,
        cards: cards,
        onOracle: MemoryConnector(
          weaver: ThreadWeaver(db),
          contradictions: ContradictionIngest(db, cards),
          dossiers: service,
        ).onOracle,
      );
      await applier.apply(
        DigestResult(
          jobId: 'j',
          cardId: 'c2',
          status: JobStatus.done,
          steps: {for (final s in DigestStep.values) s: StepStatus.ok},
          entities: const [Entity(type: EntityType.person, name: 'Marisol Vega')],
          oracle: const OracleResult(
            dossierTraits: [OracleTrait(personName: 'Marisol Vega', text: 'Loves green tea')],
          ),
        ),
        requestedSteps: const [DigestStep.oracle],
      );
      final d = (await dossiers()).single;
      expect(d.mentionedInCardIds, ['c1', 'c2']);
      expect(d.aggregatedTraits.single.text, 'Loves green tea');
    });
  });
}
