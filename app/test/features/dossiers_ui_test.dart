import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/dossiers/dossier_card.dart';
import 'package:vesper/features/dossiers/dossier_detail_screen.dart';
import 'package:vesper/features/dossiers/dossier_providers.dart';
import 'package:vesper/features/dossiers/dossiers_screen.dart';
import 'package:vesper/features/dossiers/linked_dossier_tile.dart';
import 'package:vesper/features/inspection/connection_slots.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/portrait_silhouette.dart';
import 'package:vesper/fx/wax_seal.dart';
import 'package:vesper/theme/quiet_button.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04 tasks 8.2 and 8.3: the Dossiers section, a dossier's page, rename and merge, and the
/// People section of the inspection view.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

void dossier(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

Future<void> _settle(WidgetTester tester) async {
  for (var round = 0; round < 2; round++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

MemoryCard _card(String id, DateTime at, String headline, String text, List<Entity> entities) =>
    makeCard(id, createdAt: at, headline: headline, text: text).copyWith(entities: entities);

const _marisol = Entity(type: EntityType.person, name: 'Marisol Vega');
const _teo = Entity(type: EntityType.person, name: 'Teo Alvarez');

final _cards = [
  _card(
    'c1',
    DateTime(2025, 11, 17, 9),
    'Reading list',
    'Marisol recommended The Design of Everyday Things. Worth a read.',
    const [_marisol, Entity(type: EntityType.book, name: 'The Design of Everyday Things')],
  ),
  _card('c2', DateTime(2025, 11, 19, 20), 'Draft review', 'Marisol will review the draft.', const [
    _marisol,
  ]),
  _card('c3', DateTime(2025, 11, 10, 9), 'Trip planning', 'Teo has the flights sorted.', const [
    _teo,
  ]),
  _card('c4', DateTime(2025, 11, 12, 9), 'Trip budget', 'Teo wants to split the cost.', const [
    _teo,
  ]),
  _card('c5', DateTime(2025, 11, 15, 9), 'A quiet note', 'Nobody in this one.', const []),
];

Future<VesperDatabase> _pump(
  WidgetTester tester, {
  bool withDossiers = true,
  TestScreen screen = TestScreen.desktop,
}) async {
  final db = memoryDatabase();
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), _cards);
    if (withDossiers) {
      Future<void> add(
        String id,
        String name,
        List<String> aliases,
        List<String> cards,
        String traits,
      ) async {
        await db
            .into(db.dossiers)
            .insert(
              DossiersCompanion.insert(
                id: id,
                name: name,
                aliases: aliases,
                traits: traits,
                openActionItemIds: const [],
                lastUpdatedAt: _now.toUtc(),
              ),
            );
        for (final c in cards) {
          await db
              .into(db.dossierMentions)
              .insert(DossierMentionsCompanion.insert(dossierId: id, cardId: c));
        }
      }

      await add(
        'dossier_marisol',
        'Marisol Vega',
        const ['Marisol'],
        const ['c1', 'c2'],
        '[{"text":"Prefers morning calls","sourceCardId":"c1"}]',
      );
      await add('dossier_teo', 'Teo Alvarez', const ['Teo'], const ['c3', 'c4'], '[]');
      await db
          .into(db.actionItems)
          .insert(
            ActionItemsCompanion.insert(
              id: 'a1',
              sourceCardId: 'c5',
              title: 'Send Marisol the draft',
              status: 'open',
              origin: 'scribe',
              appliedCommandIds: const [],
              createdAt: _now.toUtc(),
              updatedAt: _now.toUtc(),
              dueDate: Value(DateTime(2025, 11, 21, 17).toUtc()),
            ),
          );
    }
  });
  await pumpVesper(tester, screen: screen, database: db);
  await _settle(tester);
  return db;
}

void _go(WidgetTester tester, String location) =>
    _container(tester).read(routerProvider).go(location);

Finder get _cardsInList => find.byType(DossierCard);

void main() {
  group('the Dossiers section', () {
    dossier('lists every person as a wax-sealed card, most recently mentioned first', (
      tester,
    ) async {
      await _pump(tester);
      _go(tester, '/dossiers');
      await _settle(tester);
      expect(find.byType(DossiersScreen), findsOneWidget);
      expect(_cardsInList, findsNWidgets(2));
      final names = tester
          .widgetList<DossierCard>(_cardsInList)
          .map((c) => c.entry.dossier.name)
          .toList();
      expect(names, [
        'Marisol Vega',
        'Teo Alvarez',
      ], reason: 'c2 (Nov 19) is newer than c4 (Nov 12)');

      for (final card in tester.widgetList<DossierCard>(_cardsInList)) {
        final of = find.byWidget(card);
        expect(find.descendant(of: of, matching: find.byType(WaxSeal)), findsOneWidget);
        expect(find.descendant(of: of, matching: find.byType(PortraitSilhouette)), findsOneWidget);
      }
      final seal = tester.widget<CustomPaint>(
        find.descendant(of: find.byType(WaxSeal).first, matching: find.byType(CustomPaint)).first,
      );
      expect((seal.painter! as WaxSealPainter).initial, 'M');
      expect(find.text('Mentioned in 2 memories'), findsWidgets);
      expect(find.byType(Image), findsNothing, reason: 'no photos, ever');
    });

    dossier('says what makes a dossier when there are none', (tester) async {
      await _pump(tester, withDossiers: false);
      _go(tester, '/dossiers');
      await _settle(tester);
      expect(
        find.text('People you mention in two or more memories will appear here.'),
        findsOneWidget,
      );
      expect(_cardsInList, findsNothing);
    });

    dossier('works on a phone', (tester) async {
      await _pump(tester, screen: TestScreen.phone);
      _go(tester, '/dossiers');
      await _settle(tester);
      expect(_cardsInList, findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });

  group('a dossier page', () {
    Future<void> openMarisol(WidgetTester tester) async {
      _go(tester, '/dossiers/dossier_marisol');
      await _settle(tester);
    }

    dossier('shows the traits with their source, what they shared, open items and the feed', (
      tester,
    ) async {
      await _pump(tester);
      await openMarisol(tester);
      expect(find.byType(DossierDetailScreen), findsOneWidget);
      expect(find.text('Marisol Vega'), findsWidgets);
      expect(find.text('Also written as Marisol.'), findsOneWidget);

      expect(find.text('Traits and preferences'), findsOneWidget);
      expect(find.text('Prefers morning calls'), findsOneWidget);
      expect(find.text('From Reading list'), findsWidgets);

      expect(find.text('Shared recommendations'), findsOneWidget);
      expect(find.text('The Design of Everyday Things'), findsOneWidget);
      expect(find.byIcon(VesperIcons.recommendBook), findsOneWidget);

      expect(find.text('Open items'), findsOneWidget);
      expect(find.text('Send Marisol the draft'), findsOneWidget);
    });

    dossier('lists every memory that mentions them in chronological order', (tester) async {
      await _pump(tester);
      await openMarisol(tester);
      final first = tester.getTopLeft(find.byKey(const ValueKey('feed_c1')));
      final second = tester.getTopLeft(find.byKey(const ValueKey('feed_c2')));
      expect(first.dy, lessThan(second.dy), reason: 'oldest first');
      expect(find.byKey(const ValueKey('feed_c3')), findsNothing);
      expect(find.byKey(const ValueKey('feed_c5')), findsNothing);
    });

    dossier('Back returns to the list', (tester) async {
      await _pump(tester);
      await openMarisol(tester);
      await tester.tap(find.bySemanticsLabel('Back to People'));
      await _settle(tester);
      expect(find.byType(DossiersScreen), findsOneWidget);
    });

    dossier('Rename changes the name and keeps the old one as an alias', (tester) async {
      final db = await _pump(tester);
      await openMarisol(tester);
      await tester.tap(find.widgetWithText(QuietButton, 'Rename'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(find.byType(TextField), 'Mari V.');
      await tester.tap(find.widgetWithText(QuietButton, 'Save'));
      await _settle(tester);
      expect(find.text('Mari V.'), findsWidgets);
      final row = await tester.runAsync(
        () => (db.select(db.dossiers)..where((d) => d.id.equals('dossier_marisol'))).getSingle(),
      );
      expect(row!.name, 'Mari V.');
      expect(row.aliases, containsAll(['Marisol Vega', 'Marisol']));
    });

    dossier('Merge folds another person in after one confirmation, and no memory changes', (
      tester,
    ) async {
      final db = await _pump(tester);
      await openMarisol(tester);
      await tester.tap(find.widgetWithText(QuietButton, 'Merge'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.bySemanticsLabel('Same person: Teo Alvarez'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.textContaining('No memory is changed.'),
        findsOneWidget,
        reason: 'it says what merging does before doing it',
      );
      final before = await tester.runAsync(() => db.select(db.dossiers).get());
      expect(before, hasLength(2), reason: 'nothing happens on the first tap');
      await tester.tap(find.widgetWithText(QuietButton, 'Merge Teo Alvarez into Marisol Vega'));
      await _settle(tester);

      final rows = await tester.runAsync(() => db.select(db.dossiers).get());
      expect(rows!.map((r) => r.id), ['dossier_marisol']);
      expect(rows.single.aliases, contains('Teo Alvarez'));
      final mentions = await tester.runAsync(() => db.select(db.dossierMentions).get());
      expect(mentions!.map((m) => m.cardId).toSet(), {'c1', 'c2', 'c3', 'c4'});
      final cards = await tester.runAsync(() => db.select(db.cards).get());
      expect(cards, hasLength(5));
    });

    dossier('a missing person says so', (tester) async {
      await _pump(tester);
      _go(tester, '/dossiers/dossier_nobody');
      await _settle(tester);
      expect(find.text('This person is not in your memories any more.'), findsOneWidget);
    });
  });

  group('the People section of the inspection view', () {
    Finder inPane(Finder f) => find.descendant(of: find.byType(InspectionView), matching: f);

    dossier('lists the people a memory mentions and opens their dossier', (tester) async {
      await _pump(tester);
      _container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
      _container(tester).read(selectedCardIdProvider.notifier).select('c2');
      await _settle(tester);
      expect(inPane(find.byType(DossiersSlot)), findsOneWidget);
      expect(inPane(find.byType(LinkedDossierTile)), findsOneWidget);
      expect(inPane(find.text('Marisol Vega')), findsWidgets);
      await tester.tap(find.bySemanticsLabel(RegExp('Open the dossier of Marisol Vega.*')));
      await _settle(tester);
      expect(find.byType(DossierDetailScreen), findsOneWidget);
    });

    dossier('says plainly when no one is mentioned', (tester) async {
      await _pump(tester);
      _container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
      _container(tester).read(selectedCardIdProvider.notifier).select('c5');
      await _settle(tester);
      expect(inPane(find.text('No one is mentioned here yet.')), findsOneWidget);
    });
  });

  group('recommendations', () {
    MemoryCard card(String id, String text, List<Entity> e, {int day = 1}) =>
        _card(id, DateTime(2025, 11, day), id, text, e);

    test('only entities of memories that read like a recommendation, once each, newest first', () {
      final list = recommendationsIn(
        [
          card('a', 'She recommended Notion for the notes.', const [
            _marisol,
            Entity(type: EntityType.tool, name: 'Notion'),
          ]),
          card('b', 'A long lunch with her.', const [
            _marisol,
            Entity(type: EntityType.place, name: 'Cafe Lima'),
          ], day: 2),
          card('c', 'You should try Notion and La Mar.', const [
            Entity(type: EntityType.tool, name: 'notion'),
            Entity(type: EntityType.organization, name: 'La Mar'),
            Entity(type: EntityType.price, name: r'$40'),
          ], day: 3),
        ],
        {'marisol vega'},
      );
      expect([for (final r in list) r.name], ['notion', 'La Mar']);
      expect(list.first.cardId, 'c', reason: 'the newest memory it came up in');
    });

    test('never lists the person themself', () {
      final list = recommendationsIn(
        [
          card('a', 'Try the place Marisol Vega suggested.', const [
            Entity(type: EntityType.organization, name: 'Marisol Vega'),
          ]),
        ],
        {'marisol vega'},
      );
      expect(list, isEmpty);
    });
  });
}
