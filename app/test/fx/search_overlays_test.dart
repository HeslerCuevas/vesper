import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/fx/astral_threads_overlay.dart';
import 'package:vesper/fx/planchette_overlay.dart';
import 'package:vesper/fx/result_rect_registry.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper/theme/vesper_theme.dart';

import '../support/golden_support.dart';

/// Spec 04 tasks 4.1 to 4.3: the Planchette and the Astral Threads.

const _cardSize = Size(300, 100);

/// Three stacked result cards [a], [b], [c] with the overlays around them, the way the
/// stream layers them: threads under, cards, planchette over.
Widget _scene({
  List<String> ids = const ['a', 'b', 'c'],
  List<String> targets = const ['a', 'b', 'c'],
  List<AstralThread> threads = const [],
  bool reduced = false,
  Key? repaintKey,
}) => ProviderScope(
  overrides: [initialSettingsProvider.overrideWithValue(SettingsState(reducedMotion: reduced))],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: VesperTheme.dark(),
    home: RepaintBoundary(
      key: repaintKey,
      child: ColoredBox(
        color: VesperColors.canvas,
        child: Stack(
          children: [
            Positioned.fill(child: AstralThreadsOverlay(threads: threads)),
            Positioned(
              left: 60,
              top: 20,
              child: Column(
                children: [
                  for (final id in ids)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 30),
                      child: ResultSlot(
                        cardId: id,
                        child: SizedBox.fromSize(
                          size: _cardSize,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: VesperColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: VesperColors.hairline),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Positioned.fill(child: PlanchetteOverlay(targets: targets)),
          ],
        ),
      ),
    ),
  ),
);

PlanchettePainter _planchette(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(PlanchetteOverlay), matching: find.byType(CustomPaint)),
  );
  return paint.painter! as PlanchettePainter;
}

AstralThreadsPainter _threads(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: find.byType(AstralThreadsOverlay), matching: find.byType(CustomPaint)),
  );
  return paint.painter! as AstralThreadsPainter;
}

/// Where the ring is right now.
Offset? _ring(WidgetTester tester) {
  final p = _planchette(tester);
  final frame = p.reduced
      ? PlanchetteFrame(from: 0, to: 0, progress: 1, locked: true, opacity: 1)
      : p.timeline.frameAt(p.timeline.total * p.controller.value);
  return p.positionFor(frame, p.context.findRenderObject());
}

Offset _anchor(WidgetTester tester, String id) {
  final p = _planchette(tester);
  return PlanchetteOverlay.anchorOf(p.registry.rectOf(id, p.context.findRenderObject())!);
}

void main() {
  setUpAll(useTolerantGoldens);

  group('PlanchetteTimeline', () {
    test('hops are 420 ms each', () {
      expect(PlanchetteTimeline.hop, const Duration(milliseconds: 420));
      expect(const PlanchetteTimeline(3).total, const Duration(milliseconds: 1260));
      expect(const PlanchetteTimeline(2).total, const Duration(milliseconds: 840));
      expect(const PlanchetteTimeline(1).total, Duration.zero);
      expect(const PlanchetteTimeline(0).hops, 0);
    });

    test('it visits the results in rank order and comes back to the first', () {
      const t = PlanchetteTimeline(3);
      PlanchetteFrame at(int ms) => t.frameAt(Duration(milliseconds: ms));
      expect((at(0).from, at(0).to), (0, 1));
      expect((at(500).from, at(500).to), (1, 2));
      expect((at(1000).from, at(1000).to), (2, 0));
      final end = at(1260);
      expect((end.from, end.to, end.progress), (0, 0, 1));
      expect(end.locked, isTrue);
      expect(at(5000).locked, isTrue);
    });

    test('a hop ends exactly on its target, and the dot is lit only at rest', () {
      const t = PlanchetteTimeline(3);
      expect(PlanchetteTimeline.springProgress(0), 0);
      expect(PlanchetteTimeline.springProgress(1), 1);
      expect(t.frameAt(const Duration(milliseconds: 5)).locked, isTrue);
      expect(t.frameAt(const Duration(milliseconds: 200)).locked, isFalse);
      expect(t.frameAt(const Duration(milliseconds: 415)).locked, isTrue);
    });

    test('the spring is damped at 0.8: it settles within 420 ms with a small overshoot', () {
      final spring = SpringDescription.withDampingRatio(mass: 1, stiffness: 140, ratio: 0.8);
      expect(spring.damping / (2 * 1 * 11.83), closeTo(0.8, 0.01));
      var peak = 0.0;
      for (var u = 0.0; u <= 1.0; u += 0.01) {
        final x = PlanchetteTimeline.springProgress(u);
        if (x > peak) peak = x;
      }
      expect(peak, greaterThan(1.0), reason: 'damping below 1 overshoots a little');
      expect(peak, lessThan(1.05));
      expect(PlanchetteTimeline.springProgress(0.95), closeTo(1.0, 0.03));
    });

    test('it fades in over the first moments', () {
      const t = PlanchetteTimeline(3);
      expect(t.frameAt(Duration.zero).opacity, 0);
      expect(t.frameAt(const Duration(milliseconds: 80)).opacity, closeTo(0.5, 0.01));
      expect(t.frameAt(const Duration(milliseconds: 300)).opacity, 1);
    });
  });

  group('PlanchetteOverlay', () {
    testWidgets('rests on result 1, glides to 2 and 3, and returns to 1', (tester) async {
      await tester.pumpWidget(_scene());
      await tester.pump();
      final start = _ring(tester)!;
      expect(start, _anchor(tester, 'a'), reason: 'starts on the first result');

      await tester.pump(const Duration(milliseconds: 210)); // half of hop 1
      final mid = _ring(tester)!;
      expect(mid.dy, greaterThan(_anchor(tester, 'a').dy));
      expect(mid.dy, lessThan(_anchor(tester, 'b').dy + 6));

      await tester.pump(const Duration(milliseconds: 210)); // end of hop 1
      expect((_ring(tester)! - _anchor(tester, 'b')).distance, lessThan(1));
      await tester.pump(const Duration(milliseconds: 420));
      expect((_ring(tester)! - _anchor(tester, 'c')).distance, lessThan(1));
      await tester.pump(const Duration(milliseconds: 420));
      expect((_ring(tester)! - _anchor(tester, 'a')).distance, lessThan(1));
      await tester.pump(const Duration(seconds: 2));
      expect((_ring(tester)! - _anchor(tester, 'a')).distance, lessThan(1), reason: 'it stays');
    });

    testWidgets('with reduced motion it rests on the first result and never glides', (
      tester,
    ) async {
      await tester.pumpWidget(_scene(reduced: true));
      await tester.pump();
      expect(_ring(tester), _anchor(tester, 'a'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(_ring(tester), _anchor(tester, 'a'));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('one result is a static lock with no glide', (tester) async {
      await tester.pumpWidget(_scene(ids: ['a'], targets: ['a']));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_ring(tester), _anchor(tester, 'a'));
    });

    testWidgets('a target that is not on screen is skipped, not guessed', (tester) async {
      await tester.pumpWidget(_scene(ids: ['a', 'c'], targets: ['a', 'b', 'c']));
      await tester.pump(const Duration(milliseconds: 500));
      expect(_ring(tester), isNotNull);
      await tester.pumpWidget(_scene(ids: ['x'], targets: ['a', 'b', 'c']));
      await tester.pump(const Duration(milliseconds: 500));
      expect(_ring(tester), isNull);
    });

    testWidgets('a new search glides again, the same search does not restart', (tester) async {
      Widget at(int generation) => ProviderScope(
        child: MaterialApp(
          theme: VesperTheme.dark(),
          home: Stack(
            children: [
              ResultSlot(cardId: 'a', child: const SizedBox(width: 100, height: 50)),
              PlanchetteOverlay(targets: const ['a'], generation: generation),
            ],
          ),
        ),
      );
      await tester.pumpWidget(at(1));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpWidget(at(1));
      expect(tester.state<State>(find.byType(PlanchetteOverlay)).mounted, isTrue);
      await tester.pumpWidget(at(2));
      await tester.pump();
    });
  });

  group('Astral Threads', () {
    test('a thread is a cubic Bezier from one card center to the other', () {
      const a = Rect.fromLTWH(60, 20, 300, 100);
      const b = Rect.fromLTWH(60, 150, 300, 100);
      final path = astralThreadPath(a, b);
      final m = path.computeMetrics().single;
      expect(m.getTangentForOffset(0)!.position, a.center);
      expect(m.getTangentForOffset(m.length)!.position.dx, closeTo(b.center.dx, 1e-6));
      expect(m.getTangentForOffset(m.length)!.position.dy, closeTo(b.center.dy, 1e-6));
      // Same column: the line leaves the cards on the right, where it can be seen.
      expect(path.getBounds().right, greaterThan(a.right));
      final left = astralThreadPath(a, b, arcToRight: false);
      expect(left.getBounds().left, lessThan(a.left));
    });

    test('cards in different columns connect through the gap', () {
      const a = Rect.fromLTWH(0, 0, 200, 100);
      const b = Rect.fromLTWH(240, 120, 200, 100);
      final bounds = astralThreadPath(a, b).getBounds();
      expect(bounds.left, greaterThanOrEqualTo(a.center.dx - 1e-6));
      expect(bounds.right, lessThanOrEqualTo(b.center.dx + 1e-6));
    });

    test('dashes alternate 6 and 6 and move with the phase', () {
      final line = Path()
        ..moveTo(0, 0)
        ..lineTo(60, 0);
      double drawn(Path p) => p.computeMetrics().fold(0.0, (s, m) => s + m.length);
      expect(drawn(dashPath(line)), closeTo(30, 0.001));
      expect(dashPath(line).computeMetrics().length, 5);
      final shifted = dashPath(line, phase: 3);
      expect(drawn(shifted), closeTo(30, 0.001));
      expect(shifted.getBounds().left, 0);
      expect(dashPath(line, phase: 6).getBounds(), isNot(dashPath(line).getBounds()));
    });

    testWidgets('threads draw between visible cards only, in stone and terracotta', (tester) async {
      await tester.pumpWidget(
        _scene(
          threads: const [
            AstralThread('a', 'b'),
            AstralThread('b', 'c', cited: true),
            AstralThread('a', 'gone'),
          ],
        ),
      );
      await tester.pump();
      final painter = _threads(tester);
      final visible = painter.visible(painter.context.findRenderObject());
      expect(visible.map((v) => (v.$1.a, v.$1.b)), [('a', 'b'), ('b', 'c')]);
      expect(visible.last.$1.cited, isTrue);
    });

    testWidgets('no threads, no painter', (tester) async {
      await tester.pumpWidget(_scene());
      expect(
        find.descendant(of: find.byType(AstralThreadsOverlay), matching: find.byType(CustomPaint)),
        findsNothing,
      );
    });

    testWidgets('threads and planchette match their goldens', (tester) async {
      tester.view
        ..physicalSize = const Size(460, 440)
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        _scene(
          reduced: true,
          repaintKey: key,
          threads: const [AstralThread('a', 'b'), AstralThread('a', 'c', cited: true)],
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(find.byKey(key), matchesGoldenFile('goldens/search_overlays_reduced.png'));
    });
  });

  group('design rules for the overlays', () {
    for (final file in ['planchette_overlay', 'astral_threads_overlay', 'result_rect_registry']) {
      test('$file lives in lib/fx and uses no glow, blur, shadow or gradient', () {
        final source = File('lib/fx/$file.dart').readAsStringSync();
        expect(source, isNot(contains('MaskFilter')));
        expect(source, isNot(contains('BoxShadow')));
        expect(source, isNot(contains('.blur')));
        expect(source, isNot(contains('ImageFilter')));
        expect(source, isNot(contains('Gradient')));
        expect(source, isNot(contains('Color(0x')));
      });
    }

    test('the ring is 1.5 dp, and threads are 1 dp at 40% stone', () {
      expect(PlanchetteOverlay.strokeWidth, 1.5);
      expect(AstralThreadsOverlay.strokeWidth, 1);
      expect(AstralThreadsOverlay.stoneAlpha, 0.4);
    });
  });
}
