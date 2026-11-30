import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/connections/connected_memory_tile.dart';
import 'package:vesper/features/inspection/connection_slots.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04 task 6.3: the Connected memories section of the inspection view.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

void connected(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

Finder _inPane(Finder finder) => find.descendant(of: find.byType(InspectionView), matching: finder);

Future<void> _link(
  VesperDatabase db,
  String id,
  String a,
  String b, {
  String type = 'semantic_link',
  String why = '',
  double confidence = 0.8,
}) => db
    .into(db.threads)
    .insert(
      ThreadsCompanion.insert(
        id: id,
        aId: a.compareTo(b) < 0 ? a : b,
        bId: a.compareTo(b) < 0 ? b : a,
        sourceCardId: a,
        type: type,
        explanation: Value(why),
        confidence: confidence,
        createdAt: _now.toUtc(),
      ),
    );

typedef _Link = ({String id, String a, String b, String type, String why, double confidence});

_Link _l(
  String id,
  String a,
  String b, {
  String type = 'semantic_link',
  String why = '',
  double confidence = 0.8,
}) => (id: id, a: a, b: b, type: type, why: why, confidence: confidence);

Future<VesperDatabase> _pump(
  WidgetTester tester,
  List<MemoryCard> cards, {
  List<_Link> links = const [],
}) async {
  final db = memoryDatabase();
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), cards);
    for (final l in links) {
      await _link(db, l.id, l.a, l.b, type: l.type, why: l.why, confidence: l.confidence);
    }
  });
  await pumpVesper(tester, database: db);
  await _settle(tester);
  _container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
  _container(tester).read(selectedCardIdProvider.notifier).select('main');
  await _settle(tester);
  return db;
}

void main() {
  final cards = [
    makeCard(
      'main',
      createdAt: DateTime(2025, 11, 19, 20),
      headline: 'Pricing models',
      text: 'Three tiers.',
    ),
    makeCard(
      'voice',
      createdAt: DateTime(2025, 11, 18, 9),
      headline: 'Walk home',
      text: 'A note.',
      voice: true,
    ),
    makeCard(
      'plain',
      createdAt: DateTime(2025, 11, 17, 9),
      headline: 'Competitor prices',
      text: 'Nine to fifteen.',
    ),
    makeCard(
      'old',
      createdAt: DateTime(2025, 11, 1, 9),
      headline: 'Coffee rule',
      text: 'No coffee.',
    ),
  ];

  group('the Connected memories section', () {
    connected('says plainly that nothing is connected yet', (tester) async {
      await _pump(tester, cards);
      expect(_inPane(find.byType(ConnectedMemoriesSlot)), findsOneWidget);
      expect(_inPane(find.text('Connected memories')), findsOneWidget);
      expect(
        _inPane(find.text('Nothing here is connected to another memory yet.')),
        findsOneWidget,
      );
    });

    connected('lists connected memories strongest first, with why and quiet modality icons', (
      tester,
    ) async {
      await _pump(
        tester,
        cards,
        links: [
          _l('t1', 'main', 'plain', why: 'Both weigh what to charge.', confidence: 0.82),
          _l('t2', 'main', 'voice', why: 'You talked it over on a walk.', confidence: 0.91),
        ],
      );
      expect(_inPane(find.text('Nothing here is connected to another memory yet.')), findsNothing);
      expect(_inPane(find.byType(ConnectedMemoryTile)), findsNWidgets(2));
      final titles = tester
          .widgetList<Text>(
            find.descendant(of: find.byType(ConnectedMemoryTile), matching: find.byType(Text)),
          )
          .map((t) => t.data)
          .whereType<String>()
          .toList();
      expect(titles.indexOf('Walk home'), lessThan(titles.indexOf('Competitor prices')));
      expect(_inPane(find.text('Both weigh what to charge.')), findsOneWidget);
      expect(_inPane(find.text('You talked it over on a walk.')), findsOneWidget);
    });

    connected('shows a Lucide icon for each way the memory was kept and no format pills', (
      tester,
    ) async {
      await _pump(
        tester,
        cards,
        links: [_l('t1', 'main', 'voice', confidence: 0.9), _l('t2', 'main', 'plain')],
      );
      final tiles = find.descendant(
        of: find.byType(InspectionView),
        matching: find.byType(ConnectedMemoryTile),
      );
      expect(tiles, findsNWidgets(2));
      IconData firstIcon(Finder tile) => tester
          .widgetList<Icon>(find.descendant(of: tile, matching: find.byType(Icon)))
          .first
          .icon!;
      final voiceIcons = tester
          .widgetList<Icon>(find.descendant(of: tiles.at(0), matching: find.byType(Icon)))
          .map((i) => i.icon)
          .toList();
      expect(voiceIcons, containsAll([VesperIcons.note, VesperIcons.voice]));
      expect(firstIcon(tiles.at(1)), VesperIcons.note);
      for (final pill in ['VOICE', 'NOTE', 'Voice', 'Note', 'AUDIO', 'TEXT']) {
        expect(
          find.descendant(of: find.byType(ConnectedMemoryTile), matching: find.text(pill)),
          findsNothing,
        );
      }
      expect(find.bySemanticsLabel(RegExp('Open connected memory: Walk home. .*')), findsOneWidget);
    });

    connected('contradictions are not listed here', (tester) async {
      await _pump(
        tester,
        cards,
        links: [_l('t1', 'main', 'old', type: 'contradiction', why: 'Changed.')],
      );
      expect(_inPane(find.byType(ConnectedMemoryTile)), findsNothing);
    });

    connected('tapping one opens that memory', (tester) async {
      await _pump(
        tester,
        cards,
        links: [_l('t1', 'main', 'plain', why: 'Both weigh what to charge.')],
      );
      await tester.tap(find.bySemanticsLabel(RegExp('Open connected memory: Competitor prices.*')));
      await _settle(tester);
      expect(_container(tester).read(selectedCardIdProvider), 'plain');
    });

    connected('a thread written while the memory is open appears without a reload', (tester) async {
      final db = await _pump(tester, [cards[0], cards[2]]);
      expect(_inPane(find.byType(ConnectedMemoryTile)), findsNothing);
      await tester.runAsync(() => _link(db, 't1', 'plain', 'main', why: 'Written just now.'));
      await _settle(tester);
      expect(_inPane(find.text('Written just now.')), findsOneWidget);
    });
  });
}
