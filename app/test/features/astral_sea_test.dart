import 'dart:math' as math;
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/map/chunked_layout.dart';
import 'package:vesper/data/map/layout_runner.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/astral/astral_providers.dart';
import 'package:vesper/features/astral/astral_scene.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/fx/astral_sea_painter.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04, task 9: the Astral Sea map.

final _now = DateTime(2025, 11, 19, 21, 30);

/// Runs the layout in this isolate, so a widget test needs no worker.
class _InProcessRunner implements LayoutRunner {
  const _InProcessRunner();

  @override
  Future<AstralLayoutResult> run(AstralLayoutInput input) async => AstralLayout.compute(input);
}

MemoryCard _star(
  String id,
  int day,
  String headline,
  String text,
  List<double> v,
  List<String> tags,
) => makeCard(id, createdAt: DateTime(2025, 11, day, 9), headline: headline, text: text).copyWith(
  embedding: Embedding(model: 'test', dims: v.length, vector: v),
  topicTags: tags,
);

List<MemoryCard> _vault() => [
  for (var i = 0; i < 7; i++)
    _star(
      'coffee$i',
      10 + i,
      'Coffee note $i',
      'Coffee after lunch number $i.',
      [1, 0.05 * i, 0, 0],
      ['coffee'],
    ),
  for (var i = 0; i < 7; i++)
    _star(
      'books$i',
      10 + i,
      'Book note $i',
      'A book about rivers number $i.',
      [0, 0.05 * i, 1, 0],
      ['books'],
    ),
];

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

Future<VesperDatabase> _pumpMap(
  WidgetTester tester, {
  TestScreen screen = TestScreen.desktop,
  SettingsState settings = const SettingsState(),
  List<MemoryCard>? cards,
  LayoutRunner runner = const _InProcessRunner(),
}) async {
  final db = memoryDatabase();
  await tester.runAsync(() => storeAll(CardRepository(db, MediaStore(db)), cards ?? _vault()));
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    settings: settings,
    overrides: [layoutRunnerProvider.overrideWithValue(runner)],
  );
  _container(tester).read(routerProvider).go('/astral');
  await _settle(tester);
  return db;
}

AstralSeaPainter _painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<AstralSeaPainter>()
    .single;

/// The screen position (in the test window) of star [index].
Offset _starAt(WidgetTester tester, int index) {
  final painter = _painter(tester);
  final origin = tester.getTopLeft(
    find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
  );
  return origin + painter.camera.toScreen(painter.scene.xs[index], painter.scene.ys[index]);
}

void main() {
  void astral(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

  group('the scene', () {
    test('sizes stars by recency and keeps one line per thread', () {
      final cards = {for (final c in _vault()) c.id: c};
      final input = AstralLayoutInput(
        nodes: [
          for (final c in cards.values)
            AstralNodeInput(
              id: c.id,
              vector: Float32List.fromList(c.embedding!.vector),
              tags: c.topicTags,
            ),
        ],
      );
      final scene = AstralScene.build(
        layout: AstralLayout.compute(input),
        cards: cards,
        threads: const [
          AstralEdge('coffee0', 'coffee1'),
          AstralEdge('coffee1', 'coffee0'),
          AstralEdge('coffee0', 'books0', contradiction: true),
          AstralEdge('coffee0', 'missing'),
          AstralEdge('coffee2', 'coffee2'),
        ],
        people: const [
          AstralPerson(id: 'p1', name: 'Marisol Vega', cardIds: ['coffee0', 'books0', 'gone']),
          AstralPerson(id: 'p2', name: 'Nobody', cardIds: ['gone']),
        ],
        now: _now.toUtc(),
      );
      expect(scene.length, 14);
      expect(scene.threadA.length, 2, reason: 'the duplicate, the missing and the self thread go');
      expect(scene.threadContradiction.where((c) => c), hasLength(1));
      expect(scene.seals.map((s) => s.id), ['p1']);
      expect(scene.seals.single.initial, 'M');
      expect(scene.seals.single.stars, hasLength(2));
      final newest = scene.indexOf['coffee6']!;
      final oldest = scene.indexOf['coffee0']!;
      expect(scene.radii[newest], greaterThan(scene.radii[oldest]));
      for (var i = 0; i < scene.length; i++) {
        expect(
          scene.radii[i],
          inInclusiveRange(AstralScene.minStarRadius, AstralScene.maxStarRadius),
        );
        expect(scene.brightness[i], inInclusiveRange(0.0, 1.0));
        expect(scene.starAt(scene.xs[i], scene.ys[i], 0.5), isNotNull);
      }
    });

    test('the version changes with the vault and not with an open', () {
      final cards = _vault();
      final a = vaultVersion(cards, const []);
      expect(vaultVersion([...cards.reversed], const []), a, reason: 'order does not matter');
      expect(
        vaultVersion([
          cards.first.copyWith(lastInteractedAt: DateTime.utc(2030)),
          ...cards.skip(1),
        ], const []),
        a,
        reason: 'opening a memory does not move the stars',
      );
      expect(vaultVersion(cards.skip(1).toList(), const []), isNot(a));
      expect(vaultVersion(cards, const [AstralEdge('coffee0', 'coffee1')]), isNot(a));
      expect(
        vaultVersion([
          cards.first.copyWith(topicTags: ['x']),
          ...cards.skip(1),
        ], const []),
        isNot(a),
      );
    });

    test('the web path runs the layout in slices and gets the same map', () async {
      final input = AstralLayoutInput(
        nodes: [
          for (var i = 0; i < 80; i++)
            AstralNodeInput(
              id: 'n${i.toString().padLeft(3, '0')}',
              vector: Float32List.fromList([for (var d = 0; d < 8; d++) (i * (d + 1) % 7) - 3.0]),
              tags: ['t${i % 4}'],
            ),
        ],
      );
      var pauses = 0;
      final sliced = await runLayoutInSlices(
        input,
        budget: const Duration(microseconds: 100),
        pause: () async => pauses++,
      );
      expect(pauses, greaterThan(3), reason: 'the work is cut into slices');
      final whole = AstralLayout.compute(input);
      expect(
        [for (final p in sliced.nodes) (p.id, p.x, p.y)],
        [for (final p in whole.nodes) (p.id, p.x, p.y)],
      );
    });

    test('a worker that fails gives the grid layout, not an error', () async {
      final runner = PlatformLayoutRunner(worker: (_) async => throw StateError('no isolate'));
      final result = await runner.run(
        AstralLayoutInput(
          nodes: [
            for (var i = 0; i < 5; i++) AstralNodeInput(id: 'n$i', tags: ['x']),
          ],
        ),
      );
      expect(result.fallback, isTrue);
      expect(result.nodes, hasLength(5));
    });

    test('the platform worker computes the same map as an in-process run', () async {
      final input = AstralLayoutInput(
        nodes: [
          for (var i = 0; i < 40; i++)
            AstralNodeInput(
              id: 'n${i.toString().padLeft(3, '0')}',
              vector: Float32List.fromList([for (var d = 0; d < 8; d++) (i * (d + 3) % 11) - 5.0]),
              tags: ['t${i % 3}'],
            ),
        ],
      );
      final viaWorker = await const PlatformLayoutRunner().run(input);
      final inProcess = AstralLayout.compute(input);
      expect(
        [for (final p in viaWorker.nodes) (p.id, p.x, p.y, p.cluster)],
        [for (final p in inProcess.nodes) (p.id, p.x, p.y, p.cluster)],
      );
    });
  });

  group('the screen', () {
    astral('draws the whole vault as constellations', (tester) async {
      await _pumpMap(tester);
      expect(find.text('Astral Sea'), findsWidgets);
      expect(find.textContaining('14 memories in'), findsOneWidget);
      final painter = _painter(tester);
      expect(painter.scene.length, 14);
      // The stored embeddings reach the layout: this is the clustered map, not the grid.
      expect(painter.scene.fallback, isFalse);
      final scene = painter.scene;
      Set<int> clustersOf(String prefix) => {
        for (var i = 0; i < 7; i++) scene.clusterOf[scene.indexOf['$prefix$i']!],
      };
      expect(clustersOf('coffee').intersection(clustersOf('books')), isEmpty);
      expect(painter.camera.viewport.isEmpty, isFalse);
      // The camera shows everything once the layout arrives.
      final visible = painter.camera.visible;
      for (var i = 0; i < painter.scene.length; i++) {
        expect(visible.contains(Offset(painter.scene.xs[i], painter.scene.ys[i])), isTrue);
      }
    });

    astral('a tap on a star previews the memory, a tap on the preview opens it', (tester) async {
      await _pumpMap(tester);
      final scene = _painter(tester).scene;
      final index = scene.indexOf['coffee3']!;
      expect(find.byType(IndexCard), findsNothing);

      await tester.tapAt(_starAt(tester, index));
      await _settle(tester);
      expect(_container(tester).read(selectedCardIdProvider), 'coffee3');
      expect(find.byType(IndexCard), findsOneWidget);
      expect(find.text('Coffee note 3'), findsOneWidget);
      expect(find.byType(InspectionView), findsNothing, reason: 'the preview comes first');

      await tester.tap(find.byType(IndexCard));
      await _settle(tester);
      expect(find.byType(InspectionView), findsOneWidget);
      expect(_container(tester).read(astralInspectingProvider), isTrue);
    });

    astral('the selected memory stays selected when switching between the stream and the map', (
      tester,
    ) async {
      await _pumpMap(tester);
      final scene = _painter(tester).scene;
      await tester.tapAt(_starAt(tester, scene.indexOf['books2']!));
      await _settle(tester);
      expect(_container(tester).read(selectedCardIdProvider), 'books2');

      _container(tester).read(routerProvider).go('/stream');
      await _settle(tester);
      expect(_container(tester).read(selectedCardIdProvider), 'books2');
      expect(find.byType(InspectionView), findsOneWidget);

      _container(tester).read(routerProvider).go('/astral');
      await _settle(tester);
      expect(_container(tester).read(selectedCardIdProvider), 'books2');
      expect(_painter(tester).selected, scene.indexOf['books2']);
      expect(find.text('Book note 2'), findsOneWidget, reason: 'the preview of the same memory');
    });

    astral('searching highlights the matches and flies to the best one', (tester) async {
      await _pumpMap(tester);
      final before = _painter(tester).camera.scale;
      final container = _container(tester);
      container.read(searchControllerProvider.notifier).setQuery('rivers');
      await tester.runAsync(() => container.read(searchControllerProvider.notifier).flush());
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 900));

      final painter = _painter(tester);
      final ids = {for (final i in painter.highlight!) painter.scene.ids[i]};
      expect(ids, isNotEmpty);
      expect(ids.every((id) => id.startsWith('books')), isTrue);
      final top = container.read(searchControllerProvider).results.first.cardId;
      final index = painter.scene.indexOf[top]!;
      // The small vault already fits at a higher zoom than the fly-to floor, which never zooms out.
      expect(painter.camera.scale, greaterThanOrEqualTo(math.max(before, 1.8)));
      expect((painter.camera.centerX - painter.scene.xs[index]).abs(), lessThan(1));
      expect((painter.camera.centerY - painter.scene.ys[index]).abs(), lessThan(1));
    });

    astral('the keys pan and zoom, and 0 shows everything', (tester) async {
      await _pumpMap(tester);
      final camera = _painter(tester).camera;
      final scene = _painter(tester).scene;
      // A tap in empty space gives the map focus.
      await tester.tapAt(tester.getTopLeft(find.byType(CustomPaint).last) + const Offset(3, 3));
      await tester.pump();

      final x0 = camera.centerX;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(camera.centerX, greaterThan(x0));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(camera.centerX, lessThan(x0));

      final s0 = camera.scale;
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.pump();
      expect(camera.scale, greaterThan(s0));
      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.pump();
      expect(camera.scale, lessThan(s0));

      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();
      final visible = camera.visible;
      for (var i = 0; i < scene.length; i++) {
        expect(visible.contains(Offset(scene.xs[i], scene.ys[i])), isTrue);
      }
    });

    astral('dragging pans and the cached layer is not drawn again for it', (tester) async {
      await _pumpMap(tester);
      final painter = _painter(tester);
      final recorded = painter.cache.staticRecordings;
      expect(recorded, greaterThan(0));
      final x0 = painter.camera.centerX;
      await tester.dragFrom(tester.getCenter(find.byType(CustomPaint).last), const Offset(-120, 0));
      await tester.pump();
      expect(painter.camera.centerX, greaterThan(x0), reason: 'dragging left moves the view right');
      expect(painter.cache.staticRecordings, recorded);
    });

    astral('reduced motion holds the constellations still', (tester) async {
      await _pumpMap(tester, settings: const SettingsState(reducedMotion: true));
      final painter = _painter(tester);
      expect(painter.reducedMotion, isTrue);
      expect(painter.clock, isNull);
    });

    astral('an empty vault shows a quiet line and no map', (tester) async {
      await _pumpMap(tester, cards: const []);
      expect(find.textContaining('will gather here'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
        findsNothing,
      );
    });

    astral('a phone gets the same map with a full-screen route for the memory', (tester) async {
      await _pumpMap(tester, screen: TestScreen.phone);
      final scene = _painter(tester).scene;
      await tester.tapAt(_starAt(tester, scene.indexOf['coffee1']!));
      await _settle(tester);
      expect(find.text('Coffee note 1'), findsOneWidget);
      await tester.tap(find.byType(IndexCard));
      await _settle(tester);
      expect(_container(tester).read(routerProvider).state.uri.path, '/card/coffee1');
    });
  });
}
