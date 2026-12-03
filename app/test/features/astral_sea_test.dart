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
import 'package:vesper/features/astral/astral_camera.dart';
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

  group('the camera', () {
    AstralCamera camera() => AstralCamera()..attachViewport(const Size(400, 400));

    test('zoom stays between 0.85x and 2.2x', () {
      final c = camera()..jumpTo(scale: 10);
      expect(c.scale, AstralCamera.maxZoom);
      c.jumpTo(scale: 0.1);
      expect(c.scale, AstralCamera.minZoom);
      c.zoomAt(const Offset(200, 200), 100);
      expect(c.scale, AstralCamera.maxZoom);
      c.zoomBy(0.0001);
      expect(c.scale, AstralCamera.minZoom);
    });

    test('the view is held to the bounds plus 80 px, whatever the drag', () {
      final c = camera()
        ..setPanBounds(const Rect.fromLTRB(0, 0, 1000, 1000))
        ..jumpTo(scale: 1);
      c.jumpTo(x: 9000, y: 9000);
      expect(c.visible.right, 1000 + AstralCamera.panPadding);
      expect(c.visible.bottom, 1000 + AstralCamera.panPadding);
      c.jumpTo(x: -9000, y: -9000);
      expect(c.visible.left, -AstralCamera.panPadding);
      expect(c.visible.top, -AstralCamera.panPadding);
      c.panByScreen(const Offset(5000, 5000));
      expect(c.visible.left, -AstralCamera.panPadding);
    });

    test('the padding is in screen pixels, so it shrinks on the map as you zoom in', () {
      final c = camera()
        ..setPanBounds(const Rect.fromLTRB(0, 0, 1000, 1000))
        ..jumpTo(scale: 2);
      c.jumpTo(x: 9000);
      expect(c.visible.right, closeTo(1000 + AstralCamera.panPadding / 2, 1e-9));
    });

    test('a view bigger than the bounds is centred on them', () {
      final c = camera()
        ..setPanBounds(const Rect.fromLTRB(0, 0, 100, 100))
        ..jumpTo(x: 700, y: -300, scale: 1);
      expect(c.centerX, 50);
      expect(c.centerY, 50);
    });

    test('a smaller box, as for one constellation, moves the camera inside it', () {
      final c = camera()
        ..setPanBounds(const Rect.fromLTRB(0, 0, 1000, 1000))
        ..jumpTo(x: 900, y: 900, scale: 1);
      c.setPanBounds(const Rect.fromLTRB(0, 0, 400, 400));
      expect(c.visible.right, lessThanOrEqualTo(400 + AstralCamera.panPadding));
    });

    test('a map too big for 0.85x fits at its own lowest zoom', () {
      final c = camera();
      c.fit((0, 0, 2000, 2000));
      expect(c.scale, lessThan(AstralCamera.minZoom));
      expect(c.minScale, c.scale);
      expect(c.visible.contains(const Offset(0, 0)), isTrue);
      expect(c.visible.contains(const Offset(2000, 2000)), isTrue);
    });
  });

  group('the layout in the scene', () {
    test('stars keep 36 map units apart and pinned or central memories are primary', () {
      final cards = {
        for (final c in _vault()) c.id: c,
        'coffee2': _vault().firstWhere((c) => c.id == 'coffee2').copyWith(isPinned: true),
      };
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
        threads: const [AstralEdge('coffee0', 'coffee1')],
        people: const [
          AstralPerson(id: 'p1', name: 'Marisol Vega', cardIds: ['coffee0', 'books0']),
        ],
        now: _now.toUtc(),
      );
      for (var a = 0; a < scene.length; a++) {
        for (var b = a + 1; b < scene.length; b++) {
          if (scene.clusterOf[a] != scene.clusterOf[b]) continue;
          final d = math.sqrt(
            math.pow(scene.xs[a] - scene.xs[b], 2) + math.pow(scene.ys[a] - scene.ys[b], 2),
          );
          expect(d, greaterThanOrEqualTo(36));
        }
      }
      expect(scene.primary[scene.indexOf['coffee2']!], isTrue, reason: 'pinned');
      expect(scene.primary.where((p) => p).length, greaterThanOrEqualTo(3));
      expect(scene.neighbors[scene.indexOf['coffee0']!], [scene.indexOf['coffee1']!]);
      expect(scene.sealsOfStar[scene.indexOf['books0']!], [0]);
      final seal = scene.seals.single;
      expect(scene.grid.within(seal.x, seal.y, 20), isEmpty, reason: 'a seal never sits on a star');
      expect(scene.litStars(AstralFocus.seal(0)), {
        scene.indexOf['coffee0']!,
        scene.indexOf['books0']!,
      });
      expect(AstralScene.shortCaption('A very long note about rivers'), 'A very...');
    });
  });
  group('the screen', () {
    astral('draws the whole vault as constellations', (tester) async {
      await _pumpMap(tester);
      expect(find.text('Constellations'), findsOneWidget, reason: 'the screen header');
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
      // The view is held to the map plus 80 px, so a match near an edge may not reach the exact
      // middle, but it is always in view.
      expect(
        painter.camera.visible.contains(Offset(painter.scene.xs[index], painter.scene.ys[index])),
        isTrue,
      );
    });

    astral('the keys pan inside the bounds, zoom within 0.85x and 2.2x, and 0 shows everything', (
      tester,
    ) async {
      await _pumpMap(tester);
      final camera = _painter(tester).camera;
      final scene = _painter(tester).scene;
      // A tap in empty space gives the map focus.
      await tester.tapAt(tester.getTopLeft(find.byType(CustomPaint).last) + const Offset(3, 3));
      await tester.pump();

      // Pan as far as the keys can: the view never leaves the map for empty space.
      for (var i = 0; i < 40; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.pump();
      expect(camera.visible.overlaps(camera.panBounds!), isTrue);

      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      }
      await tester.pump();
      expect(camera.scale, closeTo(AstralCamera.maxZoom, 1e-9));
      for (var i = 0; i < 60; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      }
      await tester.pump();
      expect(camera.scale, camera.minScale);
      expect(camera.minScale, lessThanOrEqualTo(AstralCamera.minZoom));
      expect(camera.visible.overlaps(camera.panBounds!), isTrue);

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
      await tester.dragFrom(tester.getCenter(find.byType(CustomPaint).last), const Offset(-120, 0));
      await tester.pump();
      expect(painter.cache.staticRecordings, recorded);
      await tester.dragFrom(
        tester.getCenter(find.byType(CustomPaint).last),
        const Offset(-3000, -3000),
      );
      await tester.pump();
      expect(
        painter.camera.visible.overlaps(painter.camera.panBounds!),
        isTrue,
        reason: 'a long drag cannot carry the view off into empty space',
      );
    });

    astral('the map starts with no lines, and a picked memory lights only its own arcs', (
      tester,
    ) async {
      await _pumpMap(tester);
      var painter = _painter(tester);
      expect(painter.focus, isNull, reason: 'nothing picked, so nothing but stars is drawn');

      final index = painter.scene.indexOf['coffee3']!;
      await tester.tapAt(_starAt(tester, index));
      await _settle(tester);
      painter = _painter(tester);
      expect(painter.focus, AstralFocus.star(index));
      final lit = painter.scene.litStars(painter.focus!);
      expect(lit, contains(index));
      expect(lit.length, 1 + painter.scene.neighbors[index].length);

      // Picking it again elsewhere moves the focus; closing the preview ends it.
      await tester.tap(find.bySemanticsLabel('Close preview'), warnIfMissed: false);
    });

    astral('every constellation wears a badge name, and pills and cards list them', (tester) async {
      await _pumpMap(tester);
      final scene = _painter(tester).scene;
      final names = {for (var c = 0; c < scene.clusters.length; c++) scene.clusterName(c)};
      expect(names, containsAll(['Coffee', 'Books']));
      expect(find.text('All'), findsOneWidget);
      for (final name in names) {
        expect(find.text(name), findsWidgets, reason: 'a pill for $name');
      }
    });

    astral('a pill glides to its constellation and holds the view to it', (tester) async {
      await _pumpMap(tester);
      final painter = _painter(tester);
      final scene = painter.scene;
      final book = [
        for (var c = 0; c < scene.clusters.length; c++)
          if (scene.clusterName(c) == 'Books') c,
      ].first;
      await tester.tap(find.text('Books').first);
      await tester.pump(const Duration(milliseconds: 900));
      await _settle(tester);
      final now = _painter(tester);
      expect(now.activeCluster, book);
      expect(now.camera.panBounds, scene.clusterRect(book));
      final center = scene.clusterRect(book).center;
      expect((now.camera.centerX - center.dx).abs(), lessThan(40));

      await tester.tap(find.text('All'));
      await tester.pump(const Duration(milliseconds: 900));
      await _settle(tester);
      expect(_painter(tester).activeCluster, isNull);
      expect(_painter(tester).camera.panBounds, scene.boundsRect);
    });

    astral('Clusters shows a card for each constellation, and Show on map jumps back', (
      tester,
    ) async {
      await _pumpMap(tester);
      final scene = _painter(tester).scene;
      await tester.tap(find.text('Clusters'));
      await _settle(tester);
      expect(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
        findsNothing,
      );
      expect(find.text('Show on map'), findsNWidgets(scene.clusters.length));
      expect(find.textContaining('Book note'), findsWidgets);

      await tester.tap(find.text('Show on map').first);
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 900));
      final painter = _painter(tester);
      expect(painter.activeCluster, isNotNull);
      expect(painter.camera.panBounds, painter.scene.clusterRect(painter.activeCluster!));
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
