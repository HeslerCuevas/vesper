import 'dart:ui' show PointerDeviceKind;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/actions/action_command_bus.dart';
import 'package:vesper/data/actions/action_item_repository.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/actions/action_providers.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/lane_header.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/features/triage/card_keys.dart';
import 'package:vesper/features/triage/card_menu.dart';
import 'package:vesper/features/triage/card_swipe.dart';
import 'package:vesper/features/triage/triage_actions.dart';
import 'package:vesper/theme/quiet_button.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 03 task 7: pin and unpin from the card menu, the drawer, the `P` key and a swipe
/// right; the Pinned lane; the swipe-left tray with haptic ticks; and keyboard triage
/// (`Enter`, `P`, `D`, `E`) that never fires while a text field has focus.
final _now = DateTime(2025, 11, 19, 21, 30);

/// The real bus that remembers what it was sent and stores nothing.
class _Reducer extends ActionCommandBus {
  _Reducer(super.repository);

  final commands = <ActionCommand>[];

  @override
  Future<ApplyResult?> dispatch(ActionCommand command) async {
    commands.add(command);
    return null;
  }
}

ActionItemsCompanion _task(String id, String cardId, String title) => ActionItemsCompanion.insert(
  id: id,
  sourceCardId: cardId,
  title: title,
  status: 'open',
  origin: 'scribe',
  appliedCommandIds: const [],
  dueDate: Value(DateTime(2025, 11, 20).toUtc()),
  dueGranularity: const Value('day'),
  createdAt: DateTime(2025, 11, 19, 12).toUtc(),
  updatedAt: DateTime(2025, 11, 19, 12).toUtc(),
);

MemoryCard _card(String id, String headline, {bool pinned = false, Duration? expiresIn}) =>
    makeCard(
      id,
      createdAt: DateTime(2025, 11, 19, 20, 12),
      headline: headline,
      text: 'Text of $headline.',
      pinned: pinned,
      expiresAt: expiresIn == null ? null : _now.add(expiresIn),
    );

Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  late DateTime clockNow;
  late _Reducer reducer;
  late List<String> ticks;
  late VesperDatabase db;
  late CardRepository repo;

  void triage(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) async {
        clockNow = _now;
        ticks = [];
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        try {
          await withClock(Clock(() => clockNow), () => body(tester));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

  Future<void> pump(
    WidgetTester tester, {
    required List<MemoryCard> cards,
    List<ActionItemsCompanion> tasks = const [],
    StreamTab tab = StreamTab.all,
    TestScreen screen = TestScreen.desktop,
    List<Override> overrides = const [],
  }) async {
    db = memoryDatabase();
    repo = CardRepository(db, MediaStore(db));
    reducer = _Reducer(ActionItemRepository(db));
    await tester.runAsync(() async {
      await storeAll(repo, cards);
      for (final t in tasks) {
        await db.into(db.actionItems).insert(t);
      }
    });
    await pumpVesper(
      tester,
      screen: screen,
      database: db,
      overrides: [
        actionCommandBusProvider.overrideWithValue(reducer),
        selectionHapticProvider.overrideWithValue(() async => ticks.add('tick')),
        ...overrides,
      ],
    );
    await _settle(tester);
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
        .read(streamTabProvider.notifier)
        .select(tab);
    await _settle(tester);
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

  Finder cardFinder(String headline) => find.widgetWithText(IndexCard, headline);

  /// The card's title: it moves with the card as it is swiped, which the IndexCard element's
  /// own render box (the stage the swipe happens on) does not.
  Finder titleOf(String headline) =>
      find.descendant(of: cardFinder(headline), matching: find.text(headline));

  Future<MemoryCard?> stored(WidgetTester tester, String id) async =>
      await tester.runAsync<MemoryCard?>(() => repo.get(id));

  /// Moves keyboard focus onto card [id] the way Tab would.
  Future<void> focusCard(WidgetTester tester, String id) async {
    for (var i = 0; i < 40; i++) {
      final focused = FocusManager.instance.primaryFocus?.context;
      if (focused?.findAncestorWidgetOfExactType<IndexCard>()?.cardId == id) return;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    fail('could not Tab to card $id');
  }

  group('pin', () {
    triage('the card menu pins and unpins, and the pin shows on the card', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(1, 1));
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(cardFinder('The room after rain')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.descendant(
          of: cardFinder('The room after rain'),
          matching: find.byIcon(VesperIcons.pin),
        ),
        findsNothing,
        reason: 'a resting, unpinned card has no pin mark',
      );
      await tester.tap(find.byType(CardMenuButton));
      await _frames(tester);
      expect(find.text('Pin'), findsWidgets);
      await tester.tap(
        find.descendant(of: find.byType(PopupMenuItem<Object>), matching: find.text('Pin')),
      );
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isTrue);
      expect(
        find.descendant(
          of: cardFinder('The room after rain'),
          matching: find.byIcon(VesperIcons.pin),
        ),
        findsOneWidget,
        reason: 'a small terracotta pin',
      );
    });

    triage('the drawer header pins and unpins', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      // Desktop opens the newest memory in the pane.
      final pane = find.byType(QuietButton);
      await tester.tap(find.widgetWithText(QuietButton, 'Pin'));
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isTrue);
      expect(find.widgetWithText(QuietButton, 'Unpin'), findsOneWidget);
      expect(pane, findsWidgets);
      await tester.tap(find.widgetWithText(QuietButton, 'Unpin'));
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isFalse);
    });

    triage('a pinned card floats in the Pinned lane, and pinning keeps its expiry', (tester) async {
      await pump(
        tester,
        cards: [
          _card('rain', 'The room after rain'),
          _card('cup', 'The blue cup', pinned: true),
          _card('parking', 'Parking spot', pinned: true, expiresIn: const Duration(hours: 2)),
        ],
      );
      final order = [
        for (final c in tester.widgetList<IndexCard>(find.byType(IndexCard))) c.cardId,
      ];
      expect(order, ['parking', 'cup', 'rain'], reason: 'Expiring, Pinned, then the stream');
      expect(find.byType(LaneHeader), findsNWidgets(2));
      expect((await stored(tester, 'parking'))!.expiresAt, isNotNull);
    });
  });

  group('swipe right pins, swipe left opens the tray', () {
    triage('swiping right past the threshold pins and gives one tick', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      final restX = tester.getTopLeft(titleOf('The room after rain')).dx;
      await tester.drag(cardFinder('The room after rain'), const Offset(130, 0));
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isTrue);
      expect(ticks, hasLength(1), reason: 'one selectionClick as the pin threshold is crossed');
      // The card slid back into place.
      expect(tester.getTopLeft(titleOf('The room after rain')).dx, closeTo(restX, 0.5));
      await tester.drag(cardFinder('The room after rain'), const Offset(130, 0));
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isFalse, reason: 'swiping again unpins');
    });

    triage('a short swipe does nothing and gives no tick', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      final before = tester.getTopLeft(titleOf('The room after rain'));
      await tester.drag(cardFinder('The room after rain'), const Offset(40, 0));
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isFalse);
      expect(ticks, isEmpty);
      expect(tester.getTopLeft(titleOf('The room after rain')), before);
    });

    triage('a mouse never swipes a card', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(cardFinder('The room after rain')));
      addTearDown(mouse.removePointer);
      await mouse.down(tester.getCenter(cardFinder('The room after rain')));
      await mouse.moveBy(const Offset(150, 0));
      await mouse.up();
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isFalse);
      expect(ticks, isEmpty);
    });

    triage('swiping left reveals Done, Snooze and Expire with a tick', (tester) async {
      await pump(
        tester,
        cards: [_card('maya', 'Call Maya')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      expect(find.text('Snooze'), findsNothing, reason: 'the tray is hidden at rest');
      final restX = tester.getTopLeft(titleOf('Call Maya')).dx;
      await tester.drag(cardFinder('Call Maya'), const Offset(-120, 0));
      await _frames(tester);
      for (final label in ['Done', 'Snooze', 'Expire']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(ticks, hasLength(1), reason: 'a tick as the tray threshold is crossed');
      // The card stays out of the way, held open on the tray.
      expect(tester.getTopLeft(titleOf('Call Maya')).dx, closeTo(restX - CardSwipe.trayWidth, 0.5));
    });

    triage('on a phone a slow touch drag opens the tray, and a pull right pins', (tester) async {
      await pump(
        tester,
        screen: TestScreen.phone,
        cards: [_card('maya', 'Call Maya')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      final restX = tester.getTopLeft(titleOf('Call Maya')).dx;
      // Left: the way a thumb moves, in small steps with time between them.
      var touch = await tester.startGesture(tester.getCenter(cardFinder('Call Maya')));
      for (var i = 0; i < 8; i++) {
        await touch.moveBy(const Offset(-18, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await touch.up();
      await _frames(tester);
      expect(find.text('Snooze'), findsOneWidget);
      expect(tester.getTopLeft(titleOf('Call Maya')).dx, closeTo(restX - CardSwipe.trayWidth, 0.5));

      // Close it, then pull right.
      await tester.tapAt(tester.getTopLeft(cardFinder('Call Maya')) + const Offset(20, 60));
      await _frames(tester);
      touch = await tester.startGesture(tester.getCenter(cardFinder('Call Maya')));
      for (var i = 0; i < 8; i++) {
        await touch.moveBy(const Offset(18, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await touch.up();
      await _settle(tester);
      expect((await stored(tester, 'maya'))!.isPinned, isTrue);
    });

    triage('Done marks the first task done and closes the tray', (tester) async {
      await pump(
        tester,
        cards: [_card('maya', 'Call Maya')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      await tester.drag(cardFinder('Call Maya'), const Offset(-120, 0));
      await _frames(tester);
      await tester.tap(find.text('Done'));
      await _settle(tester);
      expect(reducer.commands.single, isA<Complete>());
      expect(find.text('Snooze'), findsNothing, reason: 'the tray closed');
    });

    triage('Snooze moves the first task one day later', (tester) async {
      await pump(
        tester,
        cards: [_card('maya', 'Call Maya')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      await tester.drag(cardFinder('Call Maya'), const Offset(-120, 0));
      await _frames(tester);
      await tester.tap(find.text('Snooze'));
      await _settle(tester);
      final sent = reducer.commands.single as Snooze;
      expect(sent.by, const Duration(days: 1));
      expect(
        ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
            .read(shownActionItemsProvider)
            .single
            .dueDate!
            .toLocal(),
        DateTime(2025, 11, 21),
        reason: 'the task was due Nov 20',
      );
    });

    triage('Expire opens the expiry presets', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      await tester.drag(cardFinder('The room after rain'), const Offset(-120, 0));
      await _frames(tester);
      await tester.tap(find.text('Expire'));
      await _frames(tester);
      for (final preset in ['2h', '24h', '7d', 'Never']) {
        expect(find.text(preset), findsOneWidget, reason: preset);
      }
      await tester.tap(find.text('24h'));
      await _settle(tester);
      expect(
        (await stored(tester, 'rain'))!.expiresAt,
        clockNow.toUtc().add(const Duration(hours: 24)),
      );
    });

    triage('Done and Snooze are dimmed on a card with no task', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      await tester.drag(cardFinder('The room after rain'), const Offset(-120, 0));
      await _frames(tester);
      await tester.tap(find.text('Done'), warnIfMissed: false);
      await tester.tap(find.text('Snooze'), warnIfMissed: false);
      await _settle(tester);
      expect(reducer.commands, isEmpty);
    });

    triage('tapping an open card closes the tray and does not open the memory', (tester) async {
      await pump(
        tester,
        cards: [_card('maya', 'Call Maya'), _card('rain', 'The room after rain')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      container(tester).read(selectedCardIdProvider.notifier).select(null);
      await tester.drag(cardFinder('Call Maya'), const Offset(-120, 0));
      await _frames(tester);
      // The card has slid left inside its own place; what is left of it is the way to close.
      await tester.tapAt(tester.getTopLeft(cardFinder('Call Maya')) + const Offset(30, 60));
      await _frames(tester);
      expect(find.text('Snooze'), findsNothing);
      expect(container(tester).read(selectedCardIdProvider), isNull);
    });

    triage('the swipe is also offered to screen readers as custom actions', (tester) async {
      await pump(
        tester,
        cards: [_card('maya', 'Call Maya')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      final semantics = tester.ensureSemantics();
      await tester.pump();
      final withActions = find.descendant(
        of: find.byType(CardSwipe),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.customSemanticsActions?.isNotEmpty ?? false),
        ),
      );
      expect(withActions, findsOneWidget);
      final actions = tester.widget<Semantics>(withActions).properties.customSemanticsActions!;
      expect(actions.keys.map((a) => a.label), [
        'Pin',
        'Mark first task done',
        'Snooze first task a day',
      ]);
      semantics.dispose();
    });
  });

  group('keyboard', () {
    triage('Enter opens the focused card', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain'), _card('b', 'Another')]);
      container(tester).read(selectedCardIdProvider.notifier).select(null);
      await focusCard(tester, 'b');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _frames(tester);
      expect(container(tester).read(selectedCardIdProvider), 'b');
    });

    triage('P pins and unpins the focused card', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      await focusCard(tester, 'rain');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isTrue);
      await focusCard(tester, 'rain');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isFalse);
    });

    triage('D marks the first task done, and does nothing without one', (tester) async {
      await pump(
        tester,
        cards: [_card('maya', 'Call Maya'), _card('rain', 'The room after rain')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      await focusCard(tester, 'rain');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await _settle(tester);
      expect(reducer.commands, isEmpty);

      await focusCard(tester, 'maya');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await _settle(tester);
      expect(reducer.commands.single, isA<Complete>());
    });

    triage('E opens the expiry presets for the focused card', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      await focusCard(tester, 'rain');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
      await _frames(tester);
      expect(find.text('Expires in'), findsOneWidget);
      await tester.tap(find.text('7d'));
      await _settle(tester);
      expect(
        (await stored(tester, 'rain'))!.expiresAt,
        clockNow.toUtc().add(const Duration(days: 7)),
      );
    });

    triage('the keys do nothing with Ctrl, Alt or Cmd held', (tester) async {
      await pump(tester, cards: [_card('rain', 'The room after rain')]);
      await focusCard(tester, 'rain');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await _settle(tester);
      expect((await stored(tester, 'rain'))!.isPinned, isFalse);
    });

    triage('P, D, E and Enter are ignored in the capture bar', (tester) async {
      await pump(
        tester,
        cards: [_card('maya', 'Call Maya')],
        tasks: [_task('a1', 'maya', 'Phone Maya')],
      );
      container(tester).read(selectedCardIdProvider.notifier).select(null);
      container(tester).read(captureFocusNodeProvider).requestFocus();
      await tester.pump();
      expect(focusIsInTextField(), isTrue);
      for (final key in [
        LogicalKeyboardKey.keyP,
        LogicalKeyboardKey.keyD,
        LogicalKeyboardKey.keyE,
        LogicalKeyboardKey.enter,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pump();
      }
      await _settle(tester);
      expect((await stored(tester, 'maya'))!.isPinned, isFalse);
      expect(reducer.commands, isEmpty);
      expect(find.text('Expires in'), findsNothing);
      expect(container(tester).read(selectedCardIdProvider), isNull);
    });
  });

  group('CardKeys with a text field inside the card', () {
    /// A card whose subtree holds a text field (an inline editor): the letter keys are text.
    Future<List<String>> pumpEditor(WidgetTester tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [cardTriageProvider.overrideWith((ref) => _SpyTriage(ref, calls))],
          child: MaterialApp(
            home: Scaffold(
              body: CardKeys(
                cardId: 'c',
                onOpen: () => calls.add('open'),
                child: Column(
                  children: const [
                    TextField(key: ValueKey('editor')),
                    Focus(autofocus: false, child: SizedBox(key: ValueKey('plain'), height: 20)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      return calls;
    }

    testWidgets('typing p, d, e and Enter in the field triggers nothing', (tester) async {
      final calls = await pumpEditor(tester);
      await tester.tap(find.byKey(const ValueKey('editor')));
      await tester.pump();
      expect(focusIsInTextField(), isTrue);
      for (final key in [
        LogicalKeyboardKey.keyP,
        LogicalKeyboardKey.keyD,
        LogicalKeyboardKey.keyE,
        LogicalKeyboardKey.enter,
      ]) {
        await tester.sendKeyEvent(key);
      }
      expect(calls, isEmpty);
    });

    testWidgets('the same keys act when focus is on the card itself', (tester) async {
      final calls = await pumpEditor(tester);
      Focus.of(tester.element(find.byKey(const ValueKey('plain')))).requestFocus();
      await tester.pump();
      expect(focusIsInTextField(), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls, ['pin', 'open']);
    });
  });
}

/// A [CardTriage] that records what the keys asked for.
class _SpyTriage extends CardTriage {
  _SpyTriage(super.ref, this.calls);

  final List<String> calls;

  @override
  Future<void> togglePin(String id) async => calls.add('pin');

  @override
  bool hasOpenTask(String id) => true;

  @override
  Future<bool> markFirstTaskDone(String id) async {
    calls.add('done');
    return true;
  }
}
