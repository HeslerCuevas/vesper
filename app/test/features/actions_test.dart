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
import 'package:vesper/features/actions/action_controls.dart';
import 'package:vesper/features/actions/action_providers.dart';
import 'package:vesper/features/actions/action_text.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/theme/vesper_motion.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 03 tasks 4.1 and 4.2: the controls for a card's tasks. A resting card carries one
/// quiet line at most; the controls are in the drawer and on card hover or focus; every
/// press becomes a command for the one `ActionCommandBus` (spec 05), with `Undo` for five seconds.

// Wednesday, Nov 19 2025, 9:30 PM local; the clock moves when a test says so.
var _clockNow = DateTime(2025, 11, 19, 21, 30);

/// The real bus that remembers what it was sent. By default it stores nothing, so a test sees
/// the commands and the optimistic change; with [passThrough] it writes to the database too.
class RecordingBus extends ActionCommandBus {
  RecordingBus(super.repository);

  final commands = <ActionCommand>[];
  bool fail = false;
  bool passThrough = false;

  @override
  Future<ApplyResult?> dispatch(ActionCommand command) async {
    if (fail) throw StateError('refused');
    commands.add(command);
    return passThrough ? super.dispatch(command) : null;
  }
}

void tasks(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      _clockNow = DateTime(2025, 11, 19, 21, 30);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await withClock(Clock(() => _clockNow), () => body(tester));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

/// Lets a menu, dialog or animation that was just started run to its end (the first frame
/// only starts it).
Future<void> frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// Whether the title that [text] finds is drawn with its strikethrough.
bool struckOf(WidgetTester tester, Finder text) =>
    tester.widget<StrikeText>(find.ancestor(of: text, matching: find.byType(StrikeText))).struck;

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

ActionItemsCompanion item(
  String id,
  String cardId,
  String title, {
  DateTime? due,
  String granularity = 'day',
  String status = 'open',
  DateTime? createdAt,
}) => ActionItemsCompanion.insert(
  id: id,
  sourceCardId: cardId,
  title: title,
  status: status,
  origin: 'scribe',
  appliedCommandIds: const [],
  dueDate: Value(due?.toUtc()),
  dueGranularity: Value(due == null ? null : granularity),
  createdAt: (createdAt ?? DateTime(2025, 11, 19, 12)).toUtc(),
  updatedAt: (createdAt ?? DateTime(2025, 11, 19, 12)).toUtc(),
);

class Pumped {
  Pumped(this.db, this.reducer);

  final VesperDatabase db;
  final RecordingBus reducer;
}

Future<Pumped> pumpTasks(
  WidgetTester tester, {
  required List<MemoryCard> cards,
  required List<ActionItemsCompanion> items,
  TestScreen screen = TestScreen.desktop,
  List<Override> overrides = const [],
}) async {
  final db = memoryDatabase();
  final reducer = RecordingBus(ActionItemRepository(db));
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), cards);
    for (final i in items) {
      await db.into(db.actionItems).insert(i);
    }
  });
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    overrides: [actionCommandBusProvider.overrideWithValue(reducer), ...overrides],
  );
  await settle(tester);
  ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
      .read(streamTabProvider.notifier)
      .select(StreamTab.all);
  await settle(tester);
  return Pumped(db, reducer);
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

Finder inPane(Finder f) => find.descendant(of: find.byType(InspectionView), matching: f);

Future<TestGesture> hover(WidgetTester tester, Finder target) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: const Offset(1, 1));
  addTearDown(gesture.removePointer);
  await gesture.moveTo(tester.getCenter(target));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return gesture;
}

MemoryCard card(String id, String title, {DateTime? at, DateTime? expiresAt}) => makeCard(
  id,
  createdAt: at ?? DateTime(2025, 11, 19, 20),
  headline: title,
  text: 'Text of $title.',
  expiresAt: expiresAt,
);

void main() {
  group('words for dates', () {
    final now = DateTime(2025, 11, 19, 21, 30);
    DateTime day(int d, [int m = 11]) => DateTime(2025, m, d).toUtc();

    test('due dates read as plain prose', () {
      expect(dueWords(day(19), DueGranularity.day, now: now), 'today');
      expect(dueWords(day(20), DueGranularity.day, now: now), 'tomorrow');
      expect(dueWords(day(22), DueGranularity.day, now: now), 'Saturday');
      expect(dueWords(day(30), DueGranularity.day, now: now), 'Nov 30');
      expect(dueWords(DateTime(2026, 1, 5).toUtc(), DueGranularity.day, now: now), 'Jan 5, 2026');
      expect(dueWords(day(18), DueGranularity.day, now: now), 'overdue');
    });

    test('a task due earlier today is not overdue until its time has passed', () {
      expect(dueWords(day(19), DueGranularity.day, now: now), 'today');
      final later = DateTime(2025, 11, 19, 22).toUtc();
      expect(dueWords(later, DueGranularity.time, now: now), 'today at 10:00 PM');
      final earlier = DateTime(2025, 11, 19, 9).toUtc();
      expect(dueWords(earlier, DueGranularity.time, now: now), 'overdue');
    });

    test('sentences and the control label', () {
      expect(dueSentence(null, null, now: now), 'No date yet');
      expect(dueSentence(day(20), DueGranularity.day, now: now), 'Due tomorrow');
      expect(dueSentence(day(1), DueGranularity.day, now: now), 'Overdue');
      expect(dateControlLabel(null, null, now: now), 'Set date');
      expect(dateControlLabel(day(20), DueGranularity.day, now: now), 'Tomorrow');
      expect(dateControlLabel(day(19), DueGranularity.day, now: now), 'Today');
      expect(dateControlLabel(day(22), DueGranularity.day, now: now), 'Saturday');
      expect(
        dateControlLabel(DateTime(2025, 11, 19, 22).toUtc(), DueGranularity.time, now: now),
        'Today',
      );
    });

    test('expiry in minutes, hours and days', () {
      String of(Duration d) => expiryPhrase(now.add(d), now: now);
      expect(of(const Duration(seconds: 20)), 'Expires in 1 minute');
      expect(of(const Duration(minutes: 40)), 'Expires in 40 minutes');
      expect(of(const Duration(hours: 1, minutes: 5)), 'Expires in 1 hour');
      expect(of(const Duration(hours: 5)), 'Expires in 5 hours');
      expect(of(const Duration(days: 2, hours: 3)), 'Expires in 2 days');
      expect(of(const Duration(seconds: -1)), 'Expired');
    });
  });

  group('the quiet line on a resting card', () {
    tasks('says the soonest open task and how many more, or the expiry, and nothing else', (
      tester,
    ) async {
      await pumpTasks(
        tester,
        cards: [
          card('maya', 'Call Maya', at: DateTime(2025, 11, 19, 20)),
          card('plain', 'A plain note', at: DateTime(2025, 11, 19, 19)),
          card(
            'parking',
            'Parking',
            at: DateTime(2025, 11, 19, 18),
            expiresAt: DateTime(2025, 11, 19, 23, 40),
          ),
        ],
        items: [
          item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20)),
          item('a2', 'maya', 'Send the keys', due: DateTime(2025, 11, 25)),
          item('a3', 'maya', 'Old thing', status: 'completed'),
        ],
      );
      Finder inCard(String title) => find.widgetWithText(IndexCard, title);
      expect(
        find.descendant(
          of: inCard('Call Maya'),
          matching: find.text('Phone Maya, due tomorrow, and 1 more'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: inCard('Parking'), matching: find.text('Expires in 2 hours')),
        findsOneWidget,
      );
      // A card with neither has no extra line and no controls.
      final plain = inCard('A plain note');
      expect(find.descendant(of: plain, matching: find.byType(CardActionSlot)), findsOneWidget);
      expect(
        tester.getSize(find.descendant(of: plain, matching: find.byType(CardActionSlot))).height,
        0,
      );

      // At rest: no control of any kind on any card.
      for (final label in ['Mark done', 'Dismiss', 'Undo']) {
        expect(
          find.descendant(of: find.byType(IndexCard), matching: find.text(label)),
          findsNothing,
          reason: label,
        );
      }
      expect(
        find.descendant(of: find.byType(IndexCard), matching: find.byType(ActionControlButton)),
        findsNothing,
      );
    });
  });

  group('on hover and focus', () {
    tasks('the note becomes the controls, with +N more, and the card does not change height', (
      tester,
    ) async {
      await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [
          item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20)),
          item('a2', 'maya', 'Send the keys', due: DateTime(2025, 11, 25)),
          item('a3', 'maya', 'Third thing'),
        ],
      );
      final cardFinder = find.widgetWithText(IndexCard, 'Call Maya');
      final before = tester.getSize(cardFinder);
      expect(find.descendant(of: cardFinder, matching: find.text('Mark done')), findsNothing);

      await hover(tester, cardFinder);
      Finder inside(Finder f) => find.descendant(of: cardFinder, matching: f);
      expect(inside(find.text('Mark done')), findsOneWidget);
      expect(inside(find.text('Tomorrow')), findsOneWidget);
      expect(inside(find.text('Dismiss')), findsOneWidget);
      expect(inside(find.text('+2 more')), findsOneWidget);
      expect(tester.getSize(cardFinder), before, reason: 'the stream does not jump');
      // The line that was there is gone while the controls are, not stacked with them.
      expect(inside(find.textContaining('and 2 more')), findsNothing);
    });

    tasks('keyboard focus shows them too', (tester) async {
      await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20))],
      );
      final cardFinder = find.widgetWithText(IndexCard, 'Call Maya');
      for (
        var i = 0;
        i < 40 &&
            find.descendant(of: cardFinder, matching: find.text('Mark done')).evaluate().isEmpty;
        i++
      ) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.descendant(of: cardFinder, matching: find.text('Mark done')), findsOneWidget);
    });

    tasks('pressing a control on the card does not open the card', (tester) async {
      final reducer = (await pumpTasks(
        tester,
        cards: [
          card('maya', 'Call Maya'),
          card('other', 'Another memory', at: DateTime(2025, 11, 19, 19)),
        ],
        items: [item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20))],
      )).reducer;
      containerOf(tester).read(selectedCardIdProvider.notifier).select('other');
      await settle(tester);
      final cardFinder = find.widgetWithText(IndexCard, 'Call Maya');
      await hover(tester, cardFinder);
      await tester.tap(find.descendant(of: cardFinder, matching: find.text('Mark done')));
      await settle(tester);
      expect(reducer.commands.single, isA<Complete>());
      expect(containerOf(tester).read(selectedCardIdProvider), 'other');
    });
  });

  group('in the drawer', () {
    tasks('lists two tasks with their dates and controls, then +N more', (tester) async {
      await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [
          item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20)),
          item('a2', 'maya', 'Send the keys', due: DateTime(2025, 11, 17)),
          item('a3', 'maya', 'Third thing'),
        ],
      );
      expect(inPane(find.text('To do')), findsOneWidget);
      // Soonest first: the overdue one, then tomorrow's, the undated one is behind +1 more.
      expect(inPane(find.text('Send the keys')), findsOneWidget);
      expect(inPane(find.text('Overdue')), findsWidgets);
      expect(inPane(find.text('Due tomorrow')), findsOneWidget);
      expect(inPane(find.text('Third thing')), findsNothing);
      expect(inPane(find.text('Mark done')), findsNWidgets(2));
      expect(inPane(find.text('Dismiss')), findsNWidgets(2));
      expect(inPane(find.text('+1 more')), findsOneWidget);

      await tester.tap(inPane(find.text('+1 more')));
      await settle(tester);
      expect(inPane(find.text('Third thing')), findsOneWidget);
      expect(inPane(find.text('No date yet')), findsOneWidget);
      expect(inPane(find.text('Mark done')), findsNWidgets(3));
      expect(inPane(find.text('+1 more')), findsNothing);
    });

    tasks('a memory with no tasks has no To do section', (tester) async {
      await pumpTasks(tester, cards: [card('a', 'Alpha')], items: const []);
      expect(inPane(find.text('To do')), findsNothing);
    });

    tasks('Mark done sends the command, strikes the task through and offers Undo for 5 s', (
      tester,
    ) async {
      final p = await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20))],
      );
      expect(inPane(find.text('Undo')), findsNothing);
      await tester.tap(inPane(find.text('Mark done')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final sent = p.reducer.commands.single as Complete;
      expect(sent.itemId, 'a1');
      expect(Ulid.isValid(sent.commandId), isTrue, reason: 'a ULID per tap');
      // Within one frame: struck through, done, and the controls are Undo only.
      expect(struckOf(tester, inPane(find.text('Phone Maya'))), isTrue);
      expect(inPane(find.text('Done')), findsOneWidget);
      expect(inPane(find.text('Undo')), findsOneWidget);
      expect(inPane(find.text('Mark done')), findsNothing);
      // The card's own line no longer talks about a task that is done.
      expect(
        find.descendant(of: find.byType(IndexCard), matching: find.textContaining('due tomorrow')),
        findsNothing,
      );

      // Six seconds later the chance to undo is gone; the task stays done.
      _clockNow = _clockNow.add(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 6));
      expect(inPane(find.text('Undo')), findsNothing);
      expect(inPane(find.text('Done')), findsOneWidget);
    });

    tasks('Undo within five seconds puts the task back and sends the undo', (tester) async {
      final p = await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20))],
      );
      await tester.tap(inPane(find.text('Mark done')));
      await tester.pump();
      _clockNow = _clockNow.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(inPane(find.text('Undo')));
      await tester.pump();

      expect(p.reducer.commands, hasLength(2));
      final done = p.reducer.commands[0] as Complete;
      // Undo is a compensating command, never a rewrite of history.
      final undo = p.reducer.commands[1] as Reopen;
      expect(undo.itemId, 'a1');
      expect(undo.commandId, isNot(done.commandId));
      expect(Ulid.isValid(undo.commandId), isTrue);
      expect(inPane(find.text('Mark done')), findsOneWidget);
      expect(inPane(find.text('Undo')), findsNothing);
      expect(struckOf(tester, inPane(find.text('Phone Maya'))), isFalse);
    });

    tasks('Dismiss takes the task off the list after the undo window', (tester) async {
      final p = await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [
          item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20)),
          item('a2', 'maya', 'Send the keys', due: DateTime(2025, 11, 21)),
        ],
      );
      await tester.tap(inPane(find.text('Dismiss')).first);
      await tester.pump();
      expect(p.reducer.commands.single, isA<Dismiss>());
      expect(inPane(find.text('Dismissed')), findsOneWidget);
      expect(inPane(find.text('Undo')), findsOneWidget);

      _clockNow = _clockNow.add(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 31));
      expect(inPane(find.text('Dismissed')), findsNothing);
      expect(inPane(find.text('Phone Maya')), findsNothing);
      expect(inPane(find.text('Send the keys')), findsOneWidget);
    });

    tasks('the date control offers +1 day, +1 week and Pick date', (tester) async {
      final p = await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20))],
      );
      expect(inPane(find.text('Tomorrow')), findsOneWidget);
      await tester.tap(inPane(find.text('Tomorrow')));
      await frames(tester);
      for (final entry in ['+1 day', '+1 week', 'Pick date']) {
        expect(find.text(entry), findsOneWidget, reason: entry);
      }

      await tester.tap(find.text('+1 day'));
      await frames(tester);
      var sent = p.reducer.commands.last as Snooze;
      expect(sent.by, const Duration(days: 1));
      expect(inPane(find.text('Friday')), findsOneWidget, reason: 'the label follows at once');
      expect(inPane(find.text('Undo')), findsNothing, reason: 'a snooze keeps its controls');

      await tester.tap(inPane(find.text('Friday')));
      await frames(tester);
      await tester.tap(find.text('+1 week'));
      await frames(tester);
      sent = p.reducer.commands.last as Snooze;
      expect(sent.by, const Duration(days: 7));
      expect(inPane(find.text('Nov 28')), findsOneWidget);
    });

    tasks('Pick date opens a calendar and reschedules to the day chosen', (tester) async {
      final p = await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [item('a1', 'maya', 'Phone Maya')],
      );
      expect(inPane(find.text('Set date')), findsOneWidget);
      await tester.tap(inPane(find.text('Set date')));
      await frames(tester);
      await tester.tap(find.text('Pick date'));
      await frames(tester);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('25'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('OK'));
      await frames(tester);
      final sent = p.reducer.commands.single as Reschedule;
      expect(sent.to!.toLocal(), DateTime(2025, 11, 25));
      expect(sent.granularity, DueGranularity.day);
    });

    tasks('a reducer that refuses leaves the task as it was', (tester) async {
      final p = await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20))],
      );
      p.reducer.fail = true;
      await tester.tap(inPane(find.text('Mark done')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(inPane(find.text('Mark done')), findsOneWidget);
      expect(containerOf(tester).read(actionItemsControllerProvider).pending, isEmpty);
    });

    tasks('a tap is written to the vault in one step and the pending note is dropped', (
      tester,
    ) async {
      final p = await pumpTasks(
        tester,
        cards: [card('maya', 'Call Maya')],
        items: [item('a1', 'maya', 'Phone Maya', due: DateTime(2025, 11, 20))],
      );
      p.reducer.passThrough = true;
      await tester.tap(inPane(find.text('Mark done')));
      await tester.pump();
      await settle(tester);
      final stored = await tester.runAsync(() => ActionItemRepository(p.db).byId('a1'));
      expect(stored!.status, ActionStatus.completed);
      expect(stored.appliedCommandIds, [p.reducer.commands.single.commandId]);
      expect(containerOf(tester).read(actionItemsControllerProvider).pending, isEmpty);
      expect(inPane(find.text('Done')), findsOneWidget, reason: 'now from the stored item');
      final cardRow = await tester.runAsync(
        () => (p.db.select(p.db.cards)..where((c) => c.id.equals('maya'))).getSingle(),
      );
      expect(cardRow!.lastInteractedAt, _clockNow.toUtc(), reason: 'the source card was touched');
    });
  });

  group('the command interface', () {
    test('command ids are unique and every command carries its item', () {
      final ids = {for (var i = 0; i < 500; i++) ActionCommandIds.next()};
      expect(ids, hasLength(500));
      const done = Complete(commandId: 'c1', itemId: 'a');
      expect(done.itemId, 'a');
      expect(ids.every(Ulid.isValid), isTrue);
    });

    test('the Undo bar says what happened in plain prose', () {
      final now = DateTime(2025, 11, 19, 21, 30);
      ActionItem after(DateTime? due) => ActionItem(
        id: 'a',
        sourceCardId: 'c',
        title: 'x',
        dueDate: due?.toUtc(),
        dueGranularity: due == null ? null : DueGranularity.day,
        origin: ActionOrigin.scribe,
        createdAt: now.toUtc(),
        updatedAt: now.toUtc(),
      );
      expect(
        undoMessage(
          const Complete(commandId: 'c', itemId: 'a'),
          after(null),
          now: now,
        ),
        'Marked done',
      );
      expect(
        undoMessage(
          const Dismiss(commandId: 'c', itemId: 'a'),
          after(null),
          now: now,
        ),
        'Dismissed',
      );
      expect(
        undoMessage(
          const Snooze(commandId: 'c', itemId: 'a', by: Duration(days: 1)),
          after(DateTime(2025, 11, 21)),
          now: now,
        ),
        'Moved to Friday',
      );
      expect(
        undoMessage(
          const Reschedule(commandId: 'c', itemId: 'a', to: null),
          after(null),
          now: now,
        ),
        'Date cleared',
      );
    });
  });
}
