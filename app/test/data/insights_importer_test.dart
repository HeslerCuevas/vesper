import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/dossiers/dossier_service.dart';
import 'package:vesper/data/insights/insights_importer.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/notifications/notification_repository.dart';
import 'package:vesper/data/notifications/notification_scheduler.dart';
import 'package:vesper/data/notifications/system_notifier.dart';
import 'package:vesper/data/threads/contradiction_ingest.dart';
import 'package:vesper/data/threads/thread_weaver.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/fake_system_notifier.dart';

/// Spec 06 task 3.2, Requirements 5.2 to 5.4: insights are validated, entries for unknown cards
/// are skipped, the rest is added through the normal services, counts are reported, and nothing
/// the person made is ever deleted or overwritten.
void main() {
  final t0 = DateTime.utc(2026, 11, 1, 12);
  final generated = DateTime.utc(2026, 12, 2, 2, 30);

  late VesperDatabase db;
  late CardRepository cards;
  late DossierService dossiers;
  late NotificationRepository notifications;
  late FakeSystemNotifier system;
  late InsightsImporter importer;

  setUp(() async {
    db = memoryDatabase();
    cards = CardRepository(db, MediaStore(db));
    dossiers = DossierService(db);
    notifications = NotificationRepository(db);
    system = FakeSystemNotifier(current: SystemPermission.granted);
    importer = InsightsImporter(
      database: db,
      cards: cards,
      weaver: ThreadWeaver(db),
      contradictions: ContradictionIngest(db, cards),
      dossiers: dossiers,
      notifications: NotificationScheduler(
        repository: notifications,
        system: system,
        loadItems: () async => const [],
        loadCards: () => cards.watchAll().first,
      ),
    );

    MemoryCard card(String id, String text, {int day = 0, List<String> people = const []}) =>
        makeCard(
          id,
          createdAt: t0.add(Duration(days: day)),
          headline: 'Card $id',
          text: text,
        ).copyWith(
          entities: [for (final p in people) Entity(type: EntityType.person, name: p)],
        );
    final stored = [
      card('landing', 'Voice note about the landing page layout.'),
      card('combo', 'Sketch of the landing page hero.', day: 1),
      card('new', "Let's build our project in Framework X today.", day: 90),
      card('old', 'I hate Framework X so much, never again.'),
      card('carlos1', 'Carlos Mena knows every small family restaurant.', people: ['Carlos Mena']),
      card('carlos2', 'Carlos Mena answers voice notes quickly.', day: 2, people: ['Carlos Mena']),
      card('harbor', 'A blue crate on the harbor wall.', day: 40),
    ];
    await Future.wait(stored.map(cards.upsert));
    // Two mentions make the dossier of Carlos.
    await dossiers.rebuild(stored[4], const OracleResult());
  });

  tearDown(() => db.close());

  MemoryThread thread(
    String id,
    String source,
    String target, {
    RelationshipType type = RelationshipType.semanticLink,
    double confidence = 0.8,
    ThreadQuotes? quotes,
    String explanation = 'They belong together.',
  }) => MemoryThread(
    id: id,
    sourceCardId: source,
    targetCardId: target,
    relationshipType: type,
    explanation: explanation,
    confidenceScore: confidence,
    createdAt: generated,
    quotes: quotes,
  );

  InsightsFile file({
    List<MemoryThread>? threads,
    List<MemoryThread>? contradictions,
    List<InsightTrait>? traits,
    List<MemoryThread>? serendipity,
    List<InsightEcho>? echoes,
  }) => InsightsFile(
    generatedAt: generated,
    vaultVersion: 1,
    threads: threads ?? const [],
    contradictions: contradictions ?? const [],
    dossierTraits: traits ?? const [],
    serendipity: serendipity ?? const [],
    echoes: echoes ?? const [],
  );

  final fullFile = file(
    threads: [thread('t1', 'landing', 'combo'), thread('t2', 'carlos2', 'carlos1')],
    contradictions: [
      thread(
        'c1',
        'new',
        'old',
        type: RelationshipType.contradiction,
        confidence: 0.86,
        quotes: const ThreadQuotes(
          sourceSpan: "Let's build our project in Framework X",
          targetSpan: 'I hate Framework X',
        ),
      ),
    ],
    traits: const [
      InsightTrait(
        personName: 'Carlos Mena',
        text: 'Knows every small family restaurant in the old town',
        sourceCardId: 'carlos1',
      ),
      InsightTrait(
        personName: 'Carlos',
        text: 'Answers voice notes the same day',
        sourceCardId: 'carlos2',
      ),
    ],
    serendipity: [thread('s1', 'harbor', 'old', type: RelationshipType.serendipity)],
    echoes: const [
      InsightEcho(
        title: 'Three notes about the landing page',
        contextLine: 'You wrote them this week and have not opened them since.',
        cardIds: ['landing', 'combo'],
      ),
    ],
  );

  Future<List<ThreadRow>> threadRows() =>
      (db.select(db.threads)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  /// Rows hold JSON maps, which compare by identity: compare their text.
  String dump(Iterable<ThreadRow> rows) => rows.map((r) => r.toString()).join('\n');

  Future<Map<String, MemoryCard?>> snapshotOfCards() async => {
    for (final id in ['landing', 'combo', 'new', 'old', 'carlos1', 'carlos2', 'harbor'])
      id: await cards.get(id),
  };

  group('applying a file', () {
    test('adds every kind through the normal services and reports the counts', () async {
      final report = await importer.importFile(fullFile, now: generated);

      expect(
        report,
        const InsightsImportReport(
          threads: 2,
          contradictions: 1,
          dossierTraits: 2,
          serendipity: 1,
          echoes: 1,
        ),
      );
      expect(
        report.summary,
        'Imported 2 threads, 1 contradiction, 2 dossier traits, 1 serendipity pair, '
        '1 Memory Echo.',
      );

      final rows = await threadRows();
      expect(rows.map((r) => r.type).toSet(), {'semantic_link', 'contradiction', 'serendipity'});
      final contradiction = rows.singleWhere((r) => r.type == 'contradiction');
      expect(contradiction.sourceCardId, 'new', reason: 'the badge sits on the newer card');
      expect(contradiction.quotes, {
        'sourceSpan': "Let's build our project in Framework X",
        'targetSpan': 'I hate Framework X',
      });
      expect(contradiction.resolution, isNull);
      expect(
        rows.where((r) => r.type == 'semantic_link').every((r) => r.aId.compareTo(r.bId) < 0),
        isTrue,
      );

      final carlos = (await dossiers.load()).single;
      expect(carlos.aggregatedTraits.map((t) => t.text), [
        'Knows every small family restaurant in the old town',
        'Answers voice notes the same day',
      ]);
      expect(carlos.aggregatedTraits.map((t) => t.sourceCardId), ['carlos1', 'carlos2']);

      final alerts = await notifications.all();
      final echo = alerts.singleWhere((a) => a.type == NotificationType.resurfaceDigest);
      expect(echo.title, 'Three notes about the landing page');
      expect(echo.sourceCardId, 'landing');
      expect(echo.relatedCardIds, ['landing', 'combo']);
      expect(system.shown, isEmpty, reason: 'a Memory Echo stays in the app');
    });

    test('importing the same file again adds nothing', () async {
      await importer.importFile(fullFile, now: generated);
      final threadsBefore = await threadRows();
      final dossierBefore = await dossiers.load();
      final alertsBefore = await notifications.all();

      final again = await importer.importFile(fullFile, now: generated);

      expect(again.imported, 0);
      expect(again.notApplied, 7, reason: 'every entry was already here');
      expect(again.summary, startsWith('Nothing new to import.'));
      expect(dump(await threadRows()), dump(threadsBefore));
      expect(await dossiers.load(), dossierBefore);
      expect(await notifications.all(), alertsBefore);
    });

    test('an empty file is a valid file with nothing in it', () async {
      final report = await importer.importFile(file(), now: generated);
      expect(report, const InsightsImportReport());
      expect(report.summary, 'Nothing new to import.');
    });

    test('the summary names only what happened, in the singular and the plural', () {
      expect(
        const InsightsImportReport(threads: 12, contradictions: 1, dossierTraits: 4).summary,
        'Imported 12 threads, 1 contradiction, 4 dossier traits.',
      );
      expect(const InsightsImportReport(threads: 1).summary, 'Imported 1 thread.');
      expect(
        const InsightsImportReport(threads: 1, unknownCards: 3, notApplied: 2).summary,
        'Imported 1 thread. Skipped 3 that point at memories this vault does not have. '
        '2 were already here or did not fit.',
      );
    });
  });

  group('entries for cards this vault does not have', () {
    test('are skipped and counted, and the rest is still applied', () async {
      final report = await importer.importFile(
        file(
          threads: [thread('t1', 'landing', 'combo'), thread('t2', 'landing', 'ghost')],
          contradictions: [
            thread(
              'c1',
              'ghost',
              'old',
              type: RelationshipType.contradiction,
              confidence: 0.9,
              quotes: const ThreadQuotes(
                sourceSpan: 'something said',
                targetSpan: 'I hate Framework X',
              ),
            ),
          ],
          traits: const [
            InsightTrait(personName: 'Carlos', text: 'Likes tea', sourceCardId: 'ghost'),
          ],
          serendipity: [thread('s1', 'ghost', 'harbor', type: RelationshipType.serendipity)],
          echoes: const [
            InsightEcho(title: 'T', contextLine: 'C', cardIds: ['ghost']),
          ],
        ),
        now: generated,
      );
      expect(report.threads, 1);
      expect(report.unknownCards, 5);
      expect(report.imported, 1);
      expect((await threadRows()).map((r) => r.id), ['thread_semantic_link_combo_landing']);
    });

    test('an echo keeps the cards that exist and opens the first of them', () async {
      final report = await importer.importFile(
        file(
          echoes: const [
            InsightEcho(
              title: 'Landing',
              contextLine: 'Together.',
              cardIds: ['ghost', 'combo', 'landing'],
            ),
          ],
        ),
        now: generated,
      );
      expect(report.echoes, 1);
      final echo = (await notifications.all()).single;
      expect(echo.sourceCardId, 'combo');
      expect(echo.relatedCardIds, ['combo', 'landing']);
    });
  });

  group('nothing the person made is ever overwritten or deleted', () {
    test('cards, raw inputs and user edits are byte for byte the same', () async {
      // The person edited a title and the tags by hand.
      final edited = (await cards.get('landing'))!.copyWith(
        headline: 'My own title',
        topicTags: const ['mine'],
        userEdited: const UserEdited(headline: true, tags: true),
      );
      await cards.upsert(edited);
      final before = await snapshotOfCards();

      await importer.importFile(fullFile, now: generated);

      expect(await snapshotOfCards(), before);
      final landing = (await cards.get('landing'))!;
      expect(landing.headline, 'My own title');
      expect(landing.topicTags, ['mine']);
      expect(landing.userEdited, const UserEdited(headline: true, tags: true));
      expect(landing.rawInputs.single.text, 'Voice note about the landing page layout.');
    });

    test('a contradiction the person resolved is left exactly as it is', () async {
      await db
          .into(db.threads)
          .insert(
            ThreadsCompanion.insert(
              id: 'thread_contradiction_new_old',
              aId: 'new',
              bId: 'old',
              sourceCardId: 'new',
              type: 'contradiction',
              explanation: const Value('My own note.'),
              confidence: 0.9,
              createdAt: t0,
              quotes: const Value({
                'sourceSpan': 'Framework X today',
                'targetSpan': 'I hate Framework X',
              }),
              resolution: Value({
                'state': 'resolved',
                'note': 'I changed my mind',
                'at': t0.toIso8601String(),
              }),
            ),
          );
      final before = dump(await threadRows());

      final report = await importer.importFile(
        file(contradictions: [fullFile.contradictions.single]),
        now: generated,
      );

      expect(report.contradictions, 0);
      expect(report.notApplied, 1);
      expect(dump(await threadRows()), before);
    });

    test('a thread of the same pair and type is never replaced', () async {
      final first = await importer.importFile(
        file(threads: [thread('x', 'landing', 'combo', explanation: 'First words.')]),
        now: generated,
      );
      expect(first.threads, 1);
      final second = await importer.importFile(
        file(threads: [thread('y', 'combo', 'landing', explanation: 'Other words.')]),
        now: generated,
      );
      expect(second.threads, 0);
      expect((await threadRows()).single.explanation, 'First words.');
    });

    test('dossiers keep their name, aliases and mentions; only traits are added', () async {
      final before = (await dossiers.load()).single;
      await importer.importFile(fullFile, now: generated);
      final after = (await dossiers.load()).single;
      expect(after.id, before.id);
      expect(after.name, before.name);
      expect(after.aliases, before.aliases);
      expect(after.mentionedInCardIds, before.mentionedInCardIds);
      expect(after.aggregatedTraits.length, before.aggregatedTraits.length + 2);
    });
  });

  group('what the vault refuses', () {
    test('a contradiction whose quotes are not in the cards is dropped', () async {
      final report = await importer.importFile(
        file(
          contradictions: [
            thread(
              'c1',
              'new',
              'old',
              type: RelationshipType.contradiction,
              confidence: 0.9,
              quotes: const ThreadQuotes(
                sourceSpan: 'a sentence nobody wrote',
                targetSpan: 'I hate Framework X',
              ),
            ),
          ],
        ),
        now: generated,
      );
      expect(report.contradictions, 0);
      expect(report.notApplied, 1);
      expect(await threadRows(), isEmpty);
    });

    test('a trait is added once, and only for a person the source card mentions', () async {
      const trait = InsightTrait(
        personName: 'Carlos',
        text: 'Plays chess',
        sourceCardId: 'carlos1',
      );
      final first = await importer.importFile(file(traits: [trait]), now: generated);
      expect(first.dossierTraits, 1);

      final second = await importer.importFile(file(traits: [trait]), now: generated);
      expect(second.dossierTraits, 0);
      expect((await dossiers.load()).single.aggregatedTraits, hasLength(1));

      // A card that does not mention Carlos cannot vouch for a trait of his.
      final wrongCard = await importer.importFile(
        file(
          traits: const [
            InsightTrait(personName: 'Carlos', text: 'Plays golf', sourceCardId: 'harbor'),
          ],
        ),
        now: generated,
      );
      expect(wrongCard.dossierTraits, 0);
      expect(wrongCard.notApplied, 1);
    });

    test('a card holds at most five semantic links', () async {
      final others = ['combo', 'new', 'old', 'carlos1', 'carlos2'];
      final report = await importer.importFile(
        file(
          threads: [
            for (final (i, other) in others.indexed) thread('t$i', 'landing', other),
            thread('t9', 'landing', 'harbor'),
          ],
        ),
        now: generated,
      );
      expect(report.threads, 5);
      expect(report.notApplied, 1);
      expect(
        (await threadRows()).where((r) => r.aId == 'landing' || r.bId == 'landing'),
        hasLength(5),
      );
    });

    test('a thread joining a card to itself is refused', () async {
      final report = await importer.importFile(
        file(threads: [thread('t1', 'landing', 'landing')]),
        now: generated,
      );
      expect(report.threads, 0);
      expect(report.notApplied, 1);
    });
  });

  group('a file that breaks the contract', () {
    test('changes nothing and says what is wrong', () async {
      final threadsBefore = await threadRows();
      final doc = fullFile.toJson()..['cards'] = <Object?>[];
      await expectLater(
        importer.importText(jsonEncode(doc)),
        throwsA(
          isA<InsightsFormatException>().having(
            (e) => e.problems.join(),
            'problems',
            contains('cards'),
          ),
        ),
      );
      await expectLater(importer.importText('not json'), throwsA(isA<InsightsFormatException>()));
      expect(dump(await threadRows()), dump(threadsBefore));
      expect(await notifications.all(), isEmpty);
    });

    test('importText reads the wire form of a valid file', () async {
      final report = await importer.importText(jsonEncode(fullFile.toJson()), now: generated);
      expect(report.imported, 7);
    });
  });
}
