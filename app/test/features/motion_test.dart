import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/actions/action_command_bus.dart';
import 'package:vesper/data/actions/action_item_repository.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/actions/action_providers.dart';
import 'package:vesper/features/grimoire/task_row.dart';
import 'package:vesper/features/grimoire/todo_stream.dart';
import 'package:vesper/features/settings/settings_screen.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper/theme/vesper_motion.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Everyday motion: a finished task draws its tick and strike in place, waits a beat, then folds
/// away into "Done today"; and with reduced motion on, all of it is instant and leaves nothing
/// running.

final _now = DateTime(2025, 11, 19, 21, 30);

/// A bus that keeps what it was sent and stores nothing, so the optimistic change is all there is.
class _RecordingBus extends ActionCommandBus {
  _RecordingBus(super.repository);

  final commands = <ActionCommand>[];

  @override
  Future<ApplyResult?> dispatch(ActionCommand command) async {
    commands.add(command);
    return null;
  }
}

ActionItemsCompanion _task(String id, String title) => ActionItemsCompanion.insert(
  id: id,
  sourceCardId: 'maya',
  title: title,
  status: 'open',
  origin: 'scribe',
  appliedCommandIds: const [],
  dueDate: Value(DateTime(2025, 11, 19).toUtc()),
  dueGranularity: const Value('day'),
  createdAt: DateTime(2025, 11, 19, 12).toUtc(),
  updatedAt: DateTime(2025, 11, 19, 12).toUtc(),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// The Grimoire with two tasks due today. [reduced] is the in-app Reduce motion toggle.
Future<_RecordingBus> _pumpTodos(WidgetTester tester, {bool reduced = false}) async {
  final db = memoryDatabase();
  final bus = _RecordingBus(ActionItemRepository(db));
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), [
      makeCard('maya', createdAt: DateTime(2025, 11, 19, 20), headline: 'Call Maya', text: 'Call.'),
    ]);
    await db.into(db.actionItems).insert(_task('water', 'Water the plants'));
    await db.into(db.actionItems).insert(_task('phone', 'Phone Maya'));
  });
  await pumpVesper(
    tester,
    database: db,
    settings: SettingsState(welcomeDismissed: true, reducedMotion: reduced),
    overrides: [actionCommandBusProvider.overrideWithValue(bus)],
  );
  await _settle(tester);
  ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
      .read(routerProvider)
      .go('/grimoire');
  await _settle(tester);
  return bus;
}

void _motion(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await withClock(Clock(() => _now), () => body(tester));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

Finder _inTodo(Finder f) => find.descendant(of: find.byType(TodoStream), matching: f);

Finder _titleOf(String text) => _inTodo(find.text(text));

StrikeText _strike(WidgetTester tester, String text) =>
    tester.widget<StrikeText>(find.ancestor(of: _titleOf(text), matching: find.byType(StrikeText)));

/// How much of the line is drawn through [text] now, 0 to 1.
double _strikeProgress(WidgetTester tester, String text) {
  final paint = tester.widget<CustomPaint>(
    find
        .descendant(
          of: find.ancestor(of: _titleOf(text), matching: find.byType(StrikeText)),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  // The painter is private to the widget; its progress is what is being measured.
  return (paint.foregroundPainter! as dynamic).progress as double;
}

/// Lets the pause, the fold and the removal each get the frame they start on.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _markDone(WidgetTester tester, String title) async {
  final ring = _inTodo(find.bySemanticsLabel('Mark done: $title'));
  await tester.ensureVisible(ring);
  await tester.pump();
  await tester.tap(ring);
}

void main() {
  group('finishing a task', () {
    _motion('draws its tick and strike in place, then folds into Done today', (tester) async {
      final bus = await _pumpTodos(tester);
      expect(find.byType(DoneRow), findsNothing);
      expect(_strike(tester, 'Water the plants').struck, isFalse);

      await _markDone(tester, 'Water the plants');
      await tester.pump();
      expect(bus.commands.single, isA<Complete>());

      // The first frame: it is where it was, finished, and the line has only begun.
      expect(_titleOf('Water the plants'), findsOneWidget);
      expect(_strike(tester, 'Water the plants').struck, isTrue);

      // Part way through the 220 ms strike, the line is half drawn, not snapped.
      await tester.pump(const Duration(milliseconds: 110));
      final partway = _strikeProgress(tester, 'Water the plants');
      expect(partway, greaterThan(0));
      expect(partway, lessThan(1));
      expect(_titleOf('Water the plants'), findsOneWidget, reason: 'still in place');

      // After the pause the row folds: still in the tree, now mostly gone.
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 120));
      expect(_titleOf('Water the plants'), findsOneWidget, reason: 'folding, not yet gone');
      final fading = tester.widget<AnimatedOpacity>(
        find
            .ancestor(of: _titleOf('Water the plants'), matching: find.byType(AnimatedOpacity))
            .first,
      );
      expect(fading.opacity, 0, reason: 'fading out');

      // Then it is out of the list and the footer holds it.
      await tester.pump(const Duration(milliseconds: 400));
      expect(_titleOf('Water the plants'), findsNothing);
      expect(_titleOf('Phone Maya'), findsOneWidget, reason: 'the other task stays');
      expect(_inTodo(find.text('Done today')), findsOneWidget);
    });

    _motion('reopening a done task brings it back in', (tester) async {
      final bus = await _pumpTodos(tester);
      await _markDone(tester, 'Water the plants');
      await _frames(tester);
      expect(_titleOf('Water the plants'), findsNothing);

      await tester.tap(_inTodo(find.text('Done today')));
      await _frames(tester);
      await tester.tap(find.descendant(of: find.byType(DoneRow), matching: find.text('Undo')));
      await tester.pump();
      expect(bus.commands.last, isA<Reopen>());

      // It comes back opened, drawn finished first and eased open: not there all at once.
      await tester.pump(const Duration(milliseconds: 60));
      expect(_titleOf('Water the plants'), findsOneWidget);
      await _frames(tester);
      expect(_strike(tester, 'Water the plants').struck, isFalse);
      expect(find.byType(DoneRow), findsNothing);
    });
  });

  group('with reduced motion', () {
    _motion('the in-app toggle makes a finished task leave at once', (tester) async {
      final bus = await _pumpTodos(tester, reduced: true);
      await _markDone(tester, 'Water the plants');
      await tester.pump();
      expect(bus.commands.single, isA<Complete>());

      // One frame, no choreography: it is gone and the footer holds it.
      expect(_titleOf('Water the plants'), findsNothing);
      expect(_inTodo(find.text('Done today')), findsOneWidget);
      // No tick, strike or fold was started for it: nothing of the choreography is on screen.
      expect(find.byType(DoneRow), findsNothing, reason: 'the footer is folded');
    });

    _motion('the platform request does the same', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await _pumpTodos(tester);
      await _markDone(tester, 'Water the plants');
      await tester.pump();
      expect(_titleOf('Water the plants'), findsNothing);
    });
  });

  group('in the stream', () {
    /// The stream on a phone (no drawer repeating titles) with one old memory in it.
    Future<CardRepository> pumpStream(WidgetTester tester, {bool reduced = false}) async {
      final db = memoryDatabase();
      final repo = CardRepository(db, MediaStore(db));
      await tester.runAsync(
        () => storeAll(repo, [
          makeCard(
            'old',
            createdAt: DateTime(2025, 11, 19, 19, 30),
            headline: 'Old note',
            text: 'Old.',
          ),
        ]),
      );
      await pumpVesper(
        tester,
        screen: TestScreen.phone,
        database: db,
        settings: SettingsState(welcomeDismissed: true, reducedMotion: reduced),
      );
      await _settle(tester);
      expect(find.text('Old note'), findsOneWidget);
      return repo;
    }

    Future<void> keep(WidgetTester tester, CardRepository repo, MemoryCard card) async {
      await tester.runAsync(() => storeAll(repo, [card]));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
      await tester.pump();
    }

    MemoryCard fresh({String headline = 'Fresh thought'}) =>
        makeCard('fresh', createdAt: _now, headline: headline, text: 'Just now.');

    _motion('a memory kept now fades in and settles upward', (tester) async {
      final repo = await pumpStream(tester);
      await keep(tester, repo, fresh());
      await tester.pump(const Duration(milliseconds: 60));

      final entrance = find.ancestor(
        of: find.text('Fresh thought'),
        matching: find.byType(EntranceFade),
      );
      expect(entrance, findsOneWidget);
      final opacity = tester.widget<Opacity>(
        find.descendant(of: entrance, matching: find.byType(Opacity)).first,
      );
      expect(opacity.opacity, inExclusiveRange(0, 1), reason: 'on its way in');

      await tester.pump(const Duration(milliseconds: 400));
      final settled = tester.widget<Opacity>(
        find.descendant(of: entrance, matching: find.byType(Opacity)).first,
      );
      expect(settled.opacity, 1);
      // The memory that was always there never arrived.
      expect(
        find.ancestor(of: find.text('Old note'), matching: find.byType(EntranceFade)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.ancestor(of: find.text('Old note'), matching: find.byType(EntranceFade)),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    _motion('with reduced motion a new memory is simply there', (tester) async {
      final repo = await pumpStream(tester, reduced: true);
      await keep(tester, repo, fresh());
      await tester.pump();
      final entrance = find.ancestor(
        of: find.text('Fresh thought'),
        matching: find.byType(EntranceFade),
      );
      expect(find.descendant(of: entrance, matching: find.byType(Opacity)), findsNothing);
    });

    _motion('a card refines to its new title with a crossfade', (tester) async {
      final repo = await pumpStream(tester);
      await keep(tester, repo, fresh(headline: 'Rough title'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Rough title'), findsOneWidget);

      await keep(tester, repo, fresh(headline: 'Refined title'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Rough title'), findsOneWidget, reason: 'fading out');
      expect(find.text('Refined title'), findsOneWidget, reason: 'fading in');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Rough title'), findsNothing);
      expect(find.text('Refined title'), findsOneWidget);
      expect(find.byType(IndexCard), findsWidgets);
    });

    _motion('with reduced motion the title changes at once', (tester) async {
      final repo = await pumpStream(tester, reduced: true);
      await keep(tester, repo, fresh(headline: 'Rough title'));
      await tester.pump(const Duration(milliseconds: 100));
      await keep(tester, repo, fresh(headline: 'Refined title'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Rough title'), findsNothing);
      expect(find.text('Refined title'), findsOneWidget);
    });
  });

  group('between sections', () {
    _motion('the new section fades in over 200 ms', (tester) async {
      await _pumpTodos(tester);
      final router = ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
          .read(routerProvider);
      router.go('/settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      double opacity() => tester
          .widget<FadeTransition>(
            find
                .ancestor(of: find.byType(SettingsScreen), matching: find.byType(FadeTransition))
                .first,
          )
          .opacity
          .value;
      expect(opacity(), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opacity(), 1);
    });

    _motion('with reduced motion it is simply there', (tester) async {
      await _pumpTodos(tester, reduced: true);
      ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
          .read(routerProvider)
          .go('/settings');
      await tester.pump();
      await tester.pump();
      final fade = tester.widget<FadeTransition>(
        find.ancestor(of: find.byType(SettingsScreen), matching: find.byType(FadeTransition)).first,
      );
      expect(fade.opacity.value, 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('small pieces', () {
    Future<void> pumpPiece(WidgetTester tester, Widget child, {bool reduced = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: VesperMotionScope(
              reduced: reduced,
              child: Scaffold(body: Center(child: child)),
            ),
          ),
        );

    testWidgets('an icon trades places with a soft turn, and instantly when reduced', (
      tester,
    ) async {
      Widget icon(IconData data) => IconSwap(data, size: 16, color: Colors.white);
      await pumpPiece(tester, icon(VesperIcons.pin));
      await pumpPiece(tester, icon(VesperIcons.unpin));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byIcon(VesperIcons.pin), findsOneWidget, reason: 'leaving');
      expect(find.byIcon(VesperIcons.unpin), findsOneWidget, reason: 'arriving');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(VesperIcons.pin), findsNothing);
      expect(find.byIcon(VesperIcons.unpin), findsOneWidget);

      await pumpPiece(tester, icon(VesperIcons.pin), reduced: true);
      await tester.pumpAndSettle();
      expect(find.byIcon(VesperIcons.unpin), findsNothing, reason: 'no crossfade when reduced');
      expect(find.byIcon(VesperIcons.pin), findsOneWidget);
    });

    testWidgets('a card gives under a press and not at all when reduced', (tester) async {
      double scale() => tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
      await pumpPiece(
        tester,
        const PressScale(pressed: true, child: SizedBox(width: 50, height: 50)),
      );
      expect(scale(), VesperMotion.pressScale);
      await pumpPiece(
        tester,
        const PressScale(pressed: true, child: SizedBox(width: 50, height: 50)),
        reduced: true,
      );
      expect(scale(), 1);
    });

    testWidgets('a new card settles in 8 dp over 260 ms, once', (tester) async {
      await pumpPiece(
        tester,
        const EntranceFade(child: SizedBox(width: 50, height: 50, key: Key('c'))),
      );
      double top() => tester.getTopLeft(find.byKey(const Key('c'))).dy;
      final start = top();
      await tester.pump(const Duration(milliseconds: 60));
      expect(top(), lessThan(start), reason: 'on its way up');
      await tester.pump(const Duration(milliseconds: 400));
      expect(start - top(), VesperMotion.enterOffset);
      expect(tester.binding.transientCallbackCount, 0);
    });
    testWidgets('a banner folds away while it fades, and is gone when reduced', (tester) async {
      Widget banner({required bool visible}) => BannerCollapse(
        visible: visible,
        child: const SizedBox(width: 200, height: 60, child: Text('Hello banner')),
      );
      await pumpPiece(tester, banner(visible: true));
      expect(tester.getSize(find.byType(BannerCollapse)).height, 60);
      await pumpPiece(tester, banner(visible: false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      final partway = tester.getSize(find.byType(BannerCollapse)).height;
      expect(partway, inExclusiveRange(0, 60));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Hello banner'), findsNothing);

      await pumpPiece(tester, banner(visible: true), reduced: true);
      await pumpPiece(tester, banner(visible: false), reduced: true);
      expect(find.text('Hello banner'), findsNothing, reason: 'no animation to wait for');
    });

    testWidgets('a tick fills over 180 ms and is still when reduced', (tester) async {
      await pumpPiece(tester, const TaskCheck(done: false));
      await pumpPiece(tester, const TaskCheck(done: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.binding.transientCallbackCount, greaterThan(0), reason: 'moving');
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.binding.transientCallbackCount, 0, reason: 'settled');

      await pumpPiece(tester, const TaskCheck(done: false), reduced: true);
      await pumpPiece(tester, const TaskCheck(done: true), reduced: true);
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    });
  });
}
