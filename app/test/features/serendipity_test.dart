import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/map/layout_runner.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/serendipity/serendipity_service.dart';
import 'package:vesper/data/settings/settings_repository.dart';
import 'package:vesper/features/astral/astral_providers.dart';
import 'package:vesper/features/serendipity/serendipity_card.dart';
import 'package:vesper/features/serendipity/serendipity_providers.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/astral_sea_painter.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04, task 10.2: the Serendipity pairing of the day, its card in the stream, "Shuffle
/// again", and the bottle on the shore of the Astral Sea.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

const _carlos = Entity(type: EntityType.person, name: 'Carlos');

MemoryCard _card(
  String id,
  DateTime at,
  String headline,
  List<String> tags, {
  bool carlos = true,
}) => makeCard(
  id,
  createdAt: at,
  headline: headline,
  text: '$headline, with notes.',
).copyWith(topicTags: tags, entities: [if (carlos) _carlos]);

/// Two old memories and two recent ones that all mention Carlos across different topics.
List<MemoryCard> _vault() => [
  _card('old_rent', DateTime(2025, 8, 20, 10), 'The apartment deposit', ['rent']),
  _card('old_trip', DateTime(2025, 9, 2, 10), 'Carlos and the road trip', ['travel']),
  _card('new_music', DateTime(2025, 11, 18, 18), 'A song Carlos sent', ['music']),
  _card('new_run', DateTime(2025, 11, 17, 8), 'Morning run with Carlos', ['fitness']),
  _card('plain', DateTime(2025, 11, 10, 8), 'A plain note', ['misc'], carlos: false),
];

class _InProcessRunner implements LayoutRunner {
  const _InProcessRunner();

  @override
  Future<AstralLayoutResult> run(AstralLayoutInput input) async => AstralLayout.compute(input);
}

Future<void> _settle(WidgetTester tester) async {
  for (var round = 0; round < 2; round++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell, skipOffstage: false)));

void main() {
  late VesperDatabase db;
  late SerendipityService service;

  Future<void> seed(VesperDatabase database, List<MemoryCard> cards) =>
      storeAll(CardRepository(database, MediaStore(database)), cards);

  group('the service', () {
    setUp(() {
      db = memoryDatabase();
      service = SerendipityService(db, SettingsRepository(db));
    });
    tearDown(() => db.close());

    test('a young vault has nothing to pair', () async {
      await seed(db, [
        _card('a', DateTime(2025, 11, 18), 'Recent only', ['x']),
      ]);
      expect(await service.ensureToday(now: _now), isNull);
      expect(await db.select(db.threads).get(), isEmpty);
    });

    test('draws one pair a day, records it as a serendipity thread and keeps it', () async {
      await seed(db, _vault());
      final first = await service.ensureToday(now: _now);
      expect(first, isNotNull);
      expect({first!.oldId, first.recentId}.intersection({'old_rent', 'old_trip'}), hasLength(1));
      expect({first.oldId, first.recentId}.intersection({'new_music', 'new_run'}), hasLength(1));
      expect(first.explanation, startsWith('Both mention Carlos'));

      final threads = await db.select(db.threads).get();
      expect(threads, hasLength(1));
      expect(threads.single.type, 'serendipity');
      expect(threads.single.aId.compareTo(threads.single.bId), lessThan(0));
      expect(threads.single.sourceCardId, first.recentId);
      expect(await SettingsRepository(db).get(SettingKeys.lastSerendipityDate), '2025-11-19');

      // The same day again, even from a fresh service (a restart), gives the same pair.
      final again = await SerendipityService(db, SettingsRepository(db)).ensureToday(now: _now);
      expect(again, first);
      expect(await db.select(db.threads).get(), hasLength(1));
    });

    test(
      '"Shuffle again" gives another pair at once, and never one shown in the last 30 days',
      () async {
        await seed(db, _vault());
        final seen = <String>{};
        final first = await service.ensureToday(now: _now);
        seen.add('${first!.oldId}|${first.recentId}');
        for (var i = 0; i < 6; i++) {
          // Each press is a moment later than the one before.
          final at = _now.add(Duration(seconds: i + 1));
          final next = await service.shuffleAgain(now: at);
          if (next == null) break;
          expect(seen.add('${next.oldId}|${next.recentId}'), isTrue, reason: 'no repeat');
          expect(
            await service.today(now: at),
            next,
            reason: 'the newest pair is the pair of the day',
          );
        }
        // Two old and two recent memories that share Carlos make four pairs, no more.
        expect(seen.length, 4);
        expect(await service.shuffleAgain(now: _now), isNull);
        expect(await db.select(db.threads).get(), hasLength(4));
      },
    );

    test('a new day draws a new pair, and the old one stays in its 30 day window', () async {
      await seed(db, _vault());
      final today = await service.ensureToday(now: _now);
      final tomorrow = await service.ensureToday(now: _now.add(const Duration(days: 1)));
      expect(tomorrow, isNotNull);
      expect(tomorrow!.threadId, isNot(today!.threadId));
      expect(await SettingsRepository(db).get(SettingKeys.lastSerendipityDate), '2025-11-20');
    });

    test('pairs that are linked already are not a surprise', () async {
      await seed(db, _vault());
      for (final old in ['old_rent', 'old_trip']) {
        for (final recent in ['new_music', 'new_run']) {
          final a = old.compareTo(recent) < 0 ? old : recent;
          final b = a == old ? recent : old;
          await db
              .into(db.threads)
              .insert(
                ThreadsCompanion.insert(
                  id: 'link_${old}_$recent',
                  aId: a,
                  bId: b,
                  sourceCardId: recent,
                  type: 'semantic_link',
                  confidence: 0.8,
                  createdAt: _now.toUtc(),
                ),
              );
        }
      }
      expect(await service.ensureToday(now: _now), isNull);
    });

    test('a pair from the seed that was made today is adopted as the pair of the day', () async {
      await seed(db, _vault());
      await db
          .into(db.threads)
          .insert(
            ThreadsCompanion.insert(
              id: 'thread_blue',
              aId: 'new_music',
              bId: 'old_rent',
              sourceCardId: 'new_music',
              type: 'serendipity',
              confidence: 0.6,
              createdAt: _now.toUtc(),
            ),
          );
      final today = await service.ensureToday(now: _now);
      expect(today!.threadId, 'thread_blue');
      expect(today.oldId, 'old_rent');
      expect(today.recentId, 'new_music');
    });
  });

  group('the screens', () {
    void serendipity(String name, Future<void> Function(WidgetTester tester) body) =>
        testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

    Future<VesperDatabase> pump(
      WidgetTester tester, {
      TestScreen screen = TestScreen.desktop,
      SettingsState settings = const SettingsState(),
      List<MemoryCard>? cards,
    }) async {
      final database = memoryDatabase();
      await tester.runAsync(() => seed(database, cards ?? _vault()));
      await pumpVesper(
        tester,
        screen: screen,
        database: database,
        settings: settings,
        overrides: [layoutRunnerProvider.overrideWithValue(const _InProcessRunner())],
      );
      await _settle(tester);
      return database;
    }

    serendipity('the stream shows the pairing near the top, and "Shuffle again" picks another', (
      tester,
    ) async {
      await pump(tester);
      _container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
      await _settle(tester);
      expect(find.byType(SerendipityCard), findsOneWidget);
      expect(find.text('Serendipity'), findsOneWidget);
      // The pane beside the stream lists the pair too, under Connected memories.
      final sentence = find.descendant(
        of: find.byType(SerendipityCard),
        matching: find.textContaining('Both mention Carlos'),
      );
      expect(sentence, findsOneWidget);
      final before = _container(tester).read(serendipityProvider).value!;

      await tester.tap(find.text('Shuffle again'));
      await _settle(tester);
      final after = _container(tester).read(serendipityProvider).value!;
      expect(after.threadId, isNot(before.threadId));
      expect(sentence, findsOneWidget);
    });

    serendipity('a vault with nothing to pair shows no card', (tester) async {
      await pump(
        tester,
        cards: [
          _card('a', DateTime(2025, 11, 18), 'Recent only', ['x']),
        ],
      );
      expect(find.byType(SerendipityCard), findsOneWidget);
      expect(find.text('Serendipity'), findsNothing);
      expect(_container(tester).read(serendipityBottleVisibleProvider), isFalse);
    });

    serendipity('a pair in the stream opens the memory when its title is tapped', (tester) async {
      await pump(tester);
      final today = _container(tester).read(serendipityProvider).value!;
      final title = {
        'old_rent': 'The apartment deposit',
        'old_trip': 'Carlos and the road trip',
        'new_music': 'A song Carlos sent',
        'new_run': 'Morning run with Carlos',
      }[today.recentId]!;
      await tester.tap(
        find.descendant(of: find.byType(SerendipityCard), matching: find.text(title)),
      );
      await _settle(tester);
      expect(_container(tester).read(selectedCardIdProvider), today.recentId);
    });

    serendipity('the bottle waits on the shore of the Astral Sea and opens the pair', (
      tester,
    ) async {
      await pump(tester);
      _container(tester).read(routerProvider).go('/astral');
      await _settle(tester);
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<AstralSeaPainter>()
          .single;
      expect(painter.bottle, isNotNull);

      final origin = tester.getTopLeft(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
      );
      final size = tester.getSize(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
      );
      await tester.tapAt(origin + AstralBottle.restingRect(size).center);
      await _settle(tester);
      expect(find.byType(SerendipityPairView), findsOneWidget);
      expect(find.text('Shuffle again'), findsOneWidget);
      expect(find.textContaining('Both mention Carlos'), findsOneWidget);
    });

    serendipity('on a phone the bottle rests above the tab bar and a screen reader can open it', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, screen: TestScreen.phone);
      _container(tester).read(routerProvider).go('/astral');
      await _settle(tester);
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<AstralSeaPainter>()
          .single;
      expect(painter.bottomInset, 96);
      final view = tester.getSize(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
      );
      expect(
        AstralBottle.restingRect(view, bottomInset: painter.bottomInset).bottom,
        lessThanOrEqualTo(view.height - 96),
      );

      final label = find.bySemanticsLabel("Today's Serendipity pairing");
      expect(label, findsOneWidget);
      await tester.tap(label);
      await _settle(tester);
      expect(find.byType(SerendipityPairView), findsOneWidget);
      semantics.dispose();
    });

    serendipity('reduced motion keeps the bottle still on the shore', (tester) async {
      await pump(tester, settings: const SettingsState(reducedMotion: true));
      _container(tester).read(routerProvider).go('/astral');
      await _settle(tester);
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<AstralSeaPainter>()
          .single;
      expect(painter.bottle, isNotNull);
      expect(painter.clock, isNull);
      // At rest: the rectangle does not move with time.
      const view = Size(900, 500);
      expect(
        AstralSeaPainter.bottleRectAt(view, progress: 1, bob: 0),
        AstralBottle.restingRect(view),
      );
    });

    test('the bottle drifts in from the left and bobs when motion is on', () {
      const view = Size(900, 500);
      final start = AstralSeaPainter.bottleRectAt(view, progress: 0, bob: 0);
      final middle = AstralSeaPainter.bottleRectAt(view, progress: 0.5, bob: 0);
      final end = AstralSeaPainter.bottleRectAt(view, progress: 1, bob: 0);
      expect(start.right, lessThan(0));
      expect(middle.left, greaterThan(start.left));
      expect(end.left, greaterThan(middle.left));
      expect(AstralSeaPainter.bottleRectAt(view, progress: 1, bob: 3).top, end.top + 3);
      expect(AstralSeaPainter.hitsBottle(view, end.center), isTrue);
      expect(AstralSeaPainter.hitsBottle(view, const Offset(5, 5)), isFalse);
    });
  });
}
