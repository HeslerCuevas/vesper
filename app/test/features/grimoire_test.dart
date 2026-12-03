import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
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
import 'package:vesper/features/grimoire/calendar_month.dart';
import 'package:vesper/features/grimoire/day_panel.dart';
import 'package:vesper/features/grimoire/grimoire_providers.dart';
import 'package:vesper/features/grimoire/grimoire_screen.dart';
import 'package:vesper/features/grimoire/task_row.dart';
import 'package:vesper/features/grimoire/todo_stream.dart';
import 'package:vesper/features/grimoire/undo_bar.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/theme/vesper_motion.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 05 task 2: the Temporal Grimoire at 1440x900 (two panes) and 390x844 (one column), the
/// to-do groups, the one-tap overrides with `Undo`, and the card chip and the Grimoire staying
/// in step within one frame.

// Wednesday, Nov 19 2025, 9:30 PM local; the clock moves when a test says so.
var _clockNow = DateTime(2025, 11, 19, 21, 30);

/// The real bus that remembers what it was sent. By default it stores nothing, so a test sees
/// the commands and the optimistic change that every surface shows at once.
class RecordingBus extends ActionCommandBus {
  RecordingBus(super.repository);

  final commands = <ActionCommand>[];
  bool passThrough = false;

  @override
  Future<ApplyResult?> dispatch(ActionCommand command) async {
    commands.add(command);
    return passThrough ? super.dispatch(command) : null;
  }
}

void grimoire(String name, Future<void> Function(WidgetTester tester) body, {bool skip = false}) =>
    testWidgets(skip: skip, name, (tester) async {
      _clockNow = DateTime(2025, 11, 19, 21, 30);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await withClock(Clock(() => _clockNow), () => body(tester));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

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

/// Scrolls [target] into view, then taps it (the panes scroll, a tap off screen hits nothing).
Future<void> tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

ActionItemsCompanion task(
  String id,
  String cardId,
  String title, {
  DateTime? due,
  String granularity = 'day',
  String context = '',
  bool goal = false,
}) => ActionItemsCompanion.insert(
  id: id,
  sourceCardId: cardId,
  title: title,
  contextSnippet: Value(context),
  status: 'open',
  origin: 'scribe',
  appliedCommandIds: const [],
  dueDate: Value(due?.toUtc()),
  dueGranularity: Value(due == null ? null : granularity),
  isGoal: Value(goal),
  createdAt: DateTime(2025, 11, 19, 12).toUtc(),
  updatedAt: DateTime(2025, 11, 19, 12).toUtc(),
);

MemoryCard card(String id, String title) =>
    makeCard(id, createdAt: DateTime(2025, 11, 19, 20), headline: title, text: 'Text of $title.');

class Pumped {
  Pumped(this.db, this.bus);

  final VesperDatabase db;
  final RecordingBus bus;
}

/// The Grimoire with a small vault: tasks overdue, due today, due tomorrow, later, undated,
/// and a goal with one scheduled micro-step.
Future<Pumped> pumpGrimoire(
  WidgetTester tester, {
  TestScreen screen = TestScreen.desktop,
  List<Override> overrides = const [],
  bool passThrough = false,
  GlobalKey? captureKey,
}) async {
  final db = memoryDatabase();
  final bus = RecordingBus(ActionItemRepository(db))..passThrough = passThrough;
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), [
      card('maya', 'Call Maya'),
      card('flyer', 'Concert flyer'),
      card('plan', 'Thesis plan'),
    ]);
    for (final t in [
      task(
        'late',
        'flyer',
        'Buy concert tickets',
        due: DateTime(2025, 11, 17),
        context: 'Doors at 8',
      ),
      task('today', 'maya', 'Water the plants', due: DateTime(2025, 11, 19)),
      task(
        'tomorrow',
        'maya',
        'Phone Maya',
        due: DateTime(2025, 11, 20, 18),
        granularity: 'time',
        context: 'Before she leaves',
      ),
      task('later', 'maya', 'Send the keys', due: DateTime(2025, 11, 25)),
      task('undated', 'flyer', 'Think about a gift'),
      task('goal', 'plan', 'Write the thesis', goal: true),
      for (var i = 0; i < 5; i++) task('x$i', 'plan', 'Extra $i', due: DateTime(2025, 11, 27)),
    ]) {
      await db.into(db.actionItems).insert(t);
    }
    await db
        .into(db.microSteps)
        .insert(
          MicroStepsCompanion.insert(
            id: 'goal_s0',
            actionItemId: 'goal',
            ord: 0,
            title: 'Open the notes',
            slotStart: Value(DateTime(2025, 11, 21, 10).toUtc()),
          ),
        );
  });
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    overrides: [actionCommandBusProvider.overrideWithValue(bus), ...overrides],
    captureKey: captureKey,
  );
  await settle(tester);
  containerOf(tester).read(routerProvider).go('/grimoire');
  await settle(tester);
  return Pumped(db, bus);
}

Finder inDayPanel(Finder f) => find.descendant(of: find.byType(DayPanel), matching: f);
Finder inTodo(Finder f) => find.descendant(of: find.byType(TodoStream), matching: f);
Finder dayKey(int d, {int m = 11}) => find.byKey(ValueKey('day_2025_${m}_$d'));

void main() {
  group('layout', () {
    grimoire(
      '1440x900: two panes, the month grid at 60% and the day panel with the to-dos at 40%',
      (tester) async {
        await pumpGrimoire(tester);
        expect(find.byType(CalendarMonth), findsOneWidget);
        expect(find.byType(DayPanel), findsOneWidget);
        expect(find.byType(TodoStream), findsOneWidget);
        expect(find.byType(WeekStrip), findsNothing);
        expect(
          find.descendant(of: find.byType(CalendarMonth), matching: find.byType(DayCell)),
          findsNWidgets(42),
        );

        final panes = find.descendant(
          of: find.byType(GrimoireScreen),
          matching: find.byType(SingleChildScrollView),
        );
        final left = tester.getSize(panes.at(0)).width;
        final right = tester.getSize(panes.at(1)).width;
        expect(left / (left + right), closeTo(0.6, 0.01));
        expect(
          tester.getTopLeft(find.byType(DayPanel)).dx,
          greaterThan(tester.getTopRight(panes.at(0)).dx),
        );
        expect(tester.takeException(), isNull);
      },
    );

    grimoire('1280x720 has the same two panes without overflow', (tester) async {
      await pumpGrimoire(tester, screen: TestScreen.laptop);
      expect(find.byType(CalendarMonth), findsOneWidget);
      expect(find.byType(TodoStream), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    grimoire('390x844: one column with a week strip, the day list and the to-do groups', (
      tester,
    ) async {
      await pumpGrimoire(tester, screen: TestScreen.phone);
      expect(find.byType(WeekStrip), findsOneWidget);
      expect(find.byType(CalendarMonth), findsNothing, reason: 'the month is one tap away');
      expect(
        find.descendant(of: find.byType(WeekStrip), matching: find.byType(DayCell)),
        findsNWidgets(7),
      );
      expect(find.byType(DayPanel), findsOneWidget);
      expect(find.byType(TodoStream), findsOneWidget);
      // Top to bottom: the strip, the day list, then the to-dos.
      expect(
        tester.getTopLeft(find.byType(WeekStrip)).dy,
        lessThan(tester.getTopLeft(find.byType(DayPanel)).dy),
      );
      expect(
        tester.getTopLeft(find.byType(DayPanel)).dy,
        lessThan(tester.getTopLeft(find.byType(TodoStream)).dy),
      );
      expect(tester.takeException(), isNull);
    });

    grimoire('390x844: Month opens the grid in a sheet, and choosing a day closes it', (
      tester,
    ) async {
      await pumpGrimoire(tester, screen: TestScreen.phone);
      await tester.tap(find.text('Month'));
      await frames(tester);
      expect(find.byType(CalendarMonth), findsOneWidget);
      await tester.tap(dayKey(25));
      await frames(tester);
      expect(find.byType(CalendarMonth), findsNothing, reason: 'the sheet closed');
      expect(containerOf(tester).read(selectedDayProvider), DateTime(2025, 11, 25));
      expect(inDayPanel(find.text('Send the keys')), findsOneWidget);
    });
  });

  group('the calendar', () {
    grimoire('terracotta marks overdue and next-24-hours days, stone marks later ones', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpGrimoire(tester);
      Finder label(String pattern) => find.bySemanticsLabel(RegExp(pattern));
      // Nov 17 is overdue, Nov 19 is today, Nov 20 evening is under 24 hours away.
      expect(label(r'November 17, 2025, 1 entry, some overdue'), findsOneWidget);
      expect(label(r'November 19, 2025, 1 entry, some overdue'), findsOneWidget);
      expect(label(r'November 20, 2025, 1 entry, some overdue'), findsOneWidget);
      // Nov 25 is a week away, Nov 21 holds only a micro-step: no terracotta, still an entry.
      expect(label(r'November 25, 2025, 1 entry$'), findsOneWidget);
      expect(label(r'November 21, 2025, 1 entry$'), findsOneWidget);
      expect(label(r'November 26, 2025, nothing planned'), findsOneWidget);
      semantics.dispose();
    });

    grimoire('a day shows at most three dots and "+N" for the rest', (tester) async {
      await pumpGrimoire(tester);
      expect(
        find.descendant(of: dayKey(27), matching: find.text('+2')),
        findsOneWidget,
        reason: '5 entries, 3 dots',
      );
      expect(find.descendant(of: dayKey(25), matching: find.textContaining('+')), findsNothing);
    });

    grimoire('the header steps through months and Today comes back', (tester) async {
      await pumpGrimoire(tester);
      expect(find.text('November 2025'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await frames(tester);
      expect(find.text('December 2025'), findsOneWidget);
      await tester.tap(
        find.descendant(of: find.byType(CalendarMonth), matching: find.text('Today')),
      );
      await frames(tester);
      expect(find.text('November 2025'), findsOneWidget);
      expect(containerOf(tester).read(selectedDayProvider), DateTime(2025, 11, 19));
    });

    grimoire('the week strip steps by weeks', (tester) async {
      await pumpGrimoire(tester, screen: TestScreen.phone);
      await tester.tap(find.bySemanticsLabel('Next week'));
      await frames(tester);
      expect(containerOf(tester).read(selectedDayProvider), DateTime(2025, 11, 26));
      expect(inDayPanel(find.text('Nothing planned for this day.')), findsOneWidget);
    });
  });

  group('the day panel', () {
    grimoire('lists the selected day, each entry beside its source memory', (tester) async {
      await pumpGrimoire(tester);
      await tester.tap(dayKey(20));
      await frames(tester);
      expect(inDayPanel(find.text('Phone Maya')), findsOneWidget);
      expect(inDayPanel(find.text('Before she leaves')), findsOneWidget);
      expect(inDayPanel(find.text('Due tomorrow at 6:00 PM')), findsOneWidget);
      // The source memory: a thumbnail slot (or the glyph of its kind) and its headline.
      final peek = inDayPanel(find.byType(SourceCardPeek));
      expect(peek, findsOneWidget);
      expect(find.descendant(of: peek, matching: find.text('Call Maya')), findsOneWidget);
      expect(
        tester.getSize(find.descendant(of: peek, matching: find.byType(ClipRRect))).width,
        SourceCardPeek.thumbSize,
      );
    });

    grimoire('a scheduled micro-step is on its day, with its goal', (tester) async {
      await pumpGrimoire(tester);
      await tester.tap(dayKey(21));
      await frames(tester);
      expect(inDayPanel(find.text('Open the notes')), findsOneWidget);
      expect(inDayPanel(find.textContaining('for Write the thesis')), findsOneWidget);
      expect(inDayPanel(find.byType(StepRow)), findsOneWidget);
      // The to-do stream lists the same step under Upcoming (spec 05, Requirement 5.4).
      expect(inTodo(find.byType(StepRow)), findsOneWidget);
    });

    grimoire('one tap on the source opens the inspection view on that memory', (tester) async {
      await pumpGrimoire(tester);
      expect(find.byType(InspectionView), findsNothing);
      await tester.tap(dayKey(25));
      await frames(tester);
      await tapVisible(
        tester,
        find.descendant(
          of: inDayPanel(find.byType(SourceCardPeek)),
          matching: find.text('Call Maya'),
        ),
      );
      await settle(tester);
      expect(containerOf(tester).read(selectedCardIdProvider), 'maya');
      expect(find.byType(InspectionView), findsOneWidget);
      expect(containerOf(tester).read(grimoireInspectingProvider), isTrue);
      // Esc closes the memory and the pane with it.
      containerOf(tester).read(selectedCardIdProvider.notifier).select(null);
      await settle(tester);
      expect(find.byType(InspectionView), findsNothing);
    });

    grimoire('390x844: the source opens as a full-screen memory', (tester) async {
      await pumpGrimoire(tester, screen: TestScreen.phone);
      final router = containerOf(tester).read(routerProvider);
      // The overdue task sits in the to-do list: open its source from there.
      final peek = find.descendant(
        of: inTodo(find.byType(SourceCardPeek)),
        matching: find.text('Concert flyer'),
      );
      await tapVisible(tester, peek.first);
      await settle(tester);
      expect(router.state.uri.path, '/card/flyer');
    });
  });

  group('the to-do stream', () {
    grimoire('groups Today, Upcoming and Someday in title case, soonest first', (tester) async {
      await pumpGrimoire(tester);
      for (final title in ['Today', 'Upcoming', 'Someday']) {
        expect(inTodo(find.text(title)), findsOneWidget, reason: title);
      }
      expect(find.text('TODAY'), findsNothing);
      expect(find.text('UPCOMING'), findsNothing);

      double y(String text) => tester.getTopLeft(inTodo(find.text(text)).first).dy;
      // Today holds the overdue and the due-today tasks, oldest first.
      expect(y('Today'), lessThan(y('Buy concert tickets')));
      expect(y('Buy concert tickets'), lessThan(y('Water the plants')));
      expect(y('Water the plants'), lessThan(y('Upcoming')));
      expect(y('Upcoming'), lessThan(y('Phone Maya')));
      expect(y('Phone Maya'), lessThan(y('Send the keys')));
      expect(y('Send the keys'), lessThan(y('Someday')));
      expect(y('Someday'), lessThan(y('Think about a gift')));
      expect(inTodo(find.text('Doors at 8')), findsOneWidget, reason: 'the context snippet');
      expect(inTodo(find.text('Overdue')), findsOneWidget);
    });

    grimoire('rolls over at midnight: tomorrow becomes today', (tester) async {
      await pumpGrimoire(tester);
      double y(String text) => tester.getTopLeft(inTodo(find.text(text)).first).dy;
      expect(y('Phone Maya'), greaterThan(y('Upcoming')));

      _clockNow = DateTime(2025, 11, 20, 0, 1);
      await tester.pump(const Duration(seconds: 31));
      await tester.pump(const Duration(milliseconds: 100));
      // It opens into Today over a moment.
      await frames(tester);
      expect(y('Phone Maya'), lessThan(y('Upcoming')), reason: 'now in Today');
      expect(y('Phone Maya'), greaterThan(y('Today')));
    });

    grimoire('a done task moves to a folded "Done today" footer with Undo', (tester) async {
      final p = await pumpGrimoire(tester);
      expect(inTodo(find.text('Done today')), findsNothing, reason: 'nothing done yet');
      await tapVisible(tester, inTodo(find.bySemanticsLabel('Mark done: Think about a gift')));
      await tester.pump();
      expect(p.bus.commands.single, isA<Complete>());
      // The row stays where it was for a beat, struck through, before it folds away.
      expect(struckOf(tester, inTodo(find.text('Think about a gift'))), isTrue);
      await frames(tester);
      await frames(tester);
      expect(inTodo(find.text('Think about a gift')), findsNothing);
      expect(inTodo(find.text('Done today')), findsOneWidget);
      expect(find.byType(DoneRow), findsNothing, reason: 'folded');

      await tapVisible(tester, inTodo(find.text('Done today')));
      await frames(tester);
      expect(find.byType(DoneRow), findsOneWidget);
      await tapVisible(
        tester,
        find.descendant(of: find.byType(DoneRow), matching: find.text('Undo')),
      );
      await frames(tester);
      expect(p.bus.commands.last, isA<Reopen>());
      expect(inTodo(find.text('Think about a gift')), findsOneWidget);
      expect(inTodo(find.text('Done today')), findsNothing);
    });

    grimoire('the optional Add task line keeps a note and a task under Someday', (tester) async {
      final p = await pumpGrimoire(tester);
      expect(find.byType(TextField), findsNothing);
      await tapVisible(tester, find.text('Add task'));
      await frames(tester);
      await tester.enterText(find.byType(TextField), 'Renew the passport');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      final rows = await tester.runAsync(
        () => (p.db.select(
          p.db.actionItems,
        )..where((a) => a.title.equals('Renew the passport'))).get(),
      );
      // The Scribe may already have found the task in the note; either way there is one.
      expect(rows, hasLength(1));
      expect(rows!.single.origin, isIn(['scribe', 'user']));
      expect(rows.single.dueDate, isNull);
      final cards = await tester.runAsync(
        () => CardRepository(p.db, MediaStore(p.db)).watchAll().first,
      );
      expect(cards!.where((c) => c.id == rows.single.sourceCardId), hasLength(1));
      expect(find.byType(TextField), findsNothing, reason: 'the line closed');
    });
  });

  group('one-tap overrides', () {
    Finder control(String label, String title) => inTodo(find.bySemanticsLabel('$label: $title'));

    grimoire('+1 day, +1 week and Dismiss each send one command and show at once', (tester) async {
      final p = await pumpGrimoire(tester);
      DateTime due(String id) =>
          containerOf(tester)
              .read(shownActionItemsProvider)
              .firstWhere((i) => i.id == id)
              .dueDate!
              .toLocal();

      await tapVisible(tester, control('Snooze one day', 'Send the keys'));
      await frames(tester);
      expect((p.bus.commands.last as Snooze).by, const Duration(days: 1));
      expect(due('later'), DateTime(2025, 11, 26));

      await tapVisible(tester, control('Snooze one week', 'Phone Maya'));
      await frames(tester);
      final week = p.bus.commands.last as Snooze;
      expect(week.by, const Duration(days: 7));
      expect(week.itemId, 'tomorrow');
      expect(due('tomorrow'), DateTime(2025, 11, 27, 18), reason: 'a timed task keeps its time');

      await tapVisible(tester, control('Not a task', 'Think about a gift'));
      await frames(tester);
      expect(p.bus.commands.last, isA<Dismiss>());
      expect(inTodo(find.text('Think about a gift')), findsNothing);
      expect(p.bus.commands, hasLength(3));
      // No dialog and no form got in the way.
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Dialog), findsNothing);
    });

    grimoire('Reschedule opens a date picker and moves the task to that day', (tester) async {
      final p = await pumpGrimoire(tester);
      await tapVisible(tester, control('Reschedule', 'Send the keys'));
      await frames(tester);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(
        find.descendant(of: find.byType(DatePickerDialog), matching: find.text('28')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('OK'));
      await frames(tester);
      final sent = p.bus.commands.single as Reschedule;
      expect(sent.to!.toLocal(), DateTime(2025, 11, 28));
      expect(sent.granularity, DueGranularity.day);
    });

    grimoire('every change offers Undo for five seconds, which sends the compensating command', (
      tester,
    ) async {
      final p = await pumpGrimoire(tester);
      expect(find.byType(UndoBar), findsOneWidget);
      expect(find.byType(UndoBar).evaluate().isNotEmpty, isTrue);
      expect(find.text('Undo'), findsNothing);

      await tapVisible(tester, control('Snooze one day', 'Send the keys'));
      await frames(tester);
      expect(find.text('Moved to Nov 26'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      _clockNow = _clockNow.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Undo'));
      await frames(tester);
      final undo = p.bus.commands.last as Reschedule;
      expect(undo.itemId, 'later');
      expect(undo.to, DateTime(2025, 11, 25).toUtc(), reason: 'back to the earlier date');
      expect(
        containerOf(tester)
            .read(shownActionItemsProvider)
            .firstWhere((i) => i.id == 'later')
            .dueDate!
            .toLocal(),
        DateTime(2025, 11, 25),
      );
      expect(find.text('Undo'), findsNothing);

      // And the bar takes itself away after five seconds.
      await tapVisible(tester, control('Mark done', 'Think about a gift'));
      await frames(tester);
      expect(find.text('Marked done'), findsOneWidget);
      _clockNow = _clockNow.add(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('Marked done'), findsNothing);
    });

    grimoire('390x844: swipe right completes and swipe left moves one day later', (tester) async {
      final p = await pumpGrimoire(tester, screen: TestScreen.phone);
      // A quiet day, so the task is only in the to-do list.
      await tester.tap(find.bySemanticsLabel('Next week'));
      await frames(tester);
      final row = find.byKey(const ValueKey('swipe_later'));
      await tester.ensureVisible(row);
      await tester.pump();
      await tester.drag(row, const Offset(300, 0));
      await frames(tester);
      expect(p.bus.commands, hasLength(1));
      expect(p.bus.commands.last, isA<Complete>());
      expect((p.bus.commands.last as Complete).itemId, 'later');

      final other = find.byKey(const ValueKey('swipe_tomorrow'));
      await tester.ensureVisible(other);
      await tester.pump();
      await tester.drag(other, const Offset(-300, 0));
      await frames(tester);
      final snooze = p.bus.commands.last as Snooze;
      expect(snooze.itemId, 'tomorrow');
      expect(snooze.by, const Duration(days: 1));
    });
  });

  group('one state for the card and the Grimoire', () {
    // The flyer's two tasks both fit in its drawer, so its drawer chips and the Grimoire's rows
    // are on screen together.
    Future<void> openFlyer(WidgetTester tester) async {
      await tester.tap(dayKey(17));
      await frames(tester);
      await tapVisible(
        tester,
        find.descendant(
          of: inDayPanel(find.byType(SourceCardPeek)),
          matching: find.text('Concert flyer'),
        ),
      );
      await settle(tester);
      expect(find.byType(InspectionView), findsOneWidget);
    }

    grimoire('done in the drawer shows in the Grimoire within the same frame', (tester) async {
      await pumpGrimoire(tester);
      await openFlyer(tester);
      final drawer = find.byType(InspectionView);
      expect(
        find.descendant(of: drawer, matching: find.text('Buy concert tickets')),
        findsOneWidget,
      );
      expect(inTodo(find.text('Buy concert tickets')), findsOneWidget);
      expect(inDayPanel(find.text('Buy concert tickets')), findsOneWidget);
      expect(containerOf(tester).read(calendarEntriesProvider)[DateTime(2025, 11, 17)], isNotNull);

      // One tap on the drawer's chip, one frame.
      await tester.tap(
        find.descendant(
          of: drawer,
          matching: find.bySemanticsLabel('Mark done: Buy concert tickets'),
        ),
      );
      await tester.pump();

      // It is struck at once and leaves once its row has folded away.
      expect(struckOf(tester, inTodo(find.text('Buy concert tickets'))), isTrue);
      await frames(tester);
      await frames(tester);
      expect(
        inTodo(find.text('Buy concert tickets')),
        findsNothing,
        reason: 'gone from the to-dos',
      );
      expect(
        inDayPanel(find.text('Buy concert tickets')),
        findsNothing,
        reason: 'and from the day',
      );
      expect(inTodo(find.text('Done today')), findsOneWidget);
      expect(
        containerOf(tester).read(calendarEntriesProvider)[DateTime(2025, 11, 17)],
        isNull,
        reason: 'and off the calendar',
      );
    });

    grimoire('done in the Grimoire shows on the drawer chip within the same frame', (tester) async {
      await pumpGrimoire(tester);
      await openFlyer(tester);
      final drawer = find.byType(InspectionView);
      expect(find.descendant(of: drawer, matching: find.text('Mark done')), findsWidgets);

      await tapVisible(tester, inDayPanel(find.bySemanticsLabel('Mark done: Buy concert tickets')));
      await tester.pump();

      final title = find.descendant(of: drawer, matching: find.text('Buy concert tickets'));
      expect(title, findsOneWidget);
      expect(struckOf(tester, title), isTrue);
      expect(find.descendant(of: drawer, matching: find.text('Done')), findsOneWidget);
    });

    grimoire('a snooze on the card moves the task in the Grimoire at once', (tester) async {
      await pumpGrimoire(tester);
      await openFlyer(tester);
      final drawer = find.byType(InspectionView);
      // The date control of the overdue task reads "Overdue".
      await tester.tap(find.descendant(of: drawer, matching: find.text('Overdue')).last);
      await frames(tester);
      await tester.tap(find.text('+1 week').last);
      await tester.pump();
      final shown = containerOf(tester).read(shownActionItemsProvider);
      expect(shown.firstWhere((i) => i.id == 'late').dueDate!.toLocal(), DateTime(2025, 11, 26));
      // It left Today for Upcoming within the frame.
      double y(String text) => tester.getTopLeft(inTodo(find.text(text)).first).dy;
      expect(y('Buy concert tickets'), greaterThan(y('Upcoming')));
    });
  });
}
