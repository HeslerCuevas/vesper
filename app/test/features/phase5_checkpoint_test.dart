import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/notifications/system_notifier.dart';
import 'package:vesper/features/actions/action_providers.dart';
import 'package:vesper/features/grimoire/day_panel.dart';
import 'package:vesper/features/grimoire/grimoire_providers.dart';
import 'package:vesper/features/grimoire/task_row.dart';
import 'package:vesper/features/grimoire/todo_stream.dart';
import 'package:vesper/features/notifications/notification_center.dart';
import 'package:vesper/features/notifications/notification_providers.dart';
import 'package:vesper/features/settings/settings_action_row.dart';
import 'package:vesper/theme/quiet_button.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/fake_system_notifier.dart';

/// Spec 05 task 7.1, end to end on the bundled Guest Vault: the seeded concert flyer's task is on
/// the right calendar day beside the flyer, completing it on the card shows in the Grimoire, the
/// seeded goal splits into scheduled steps, and the demo notification opens its card. It runs
/// on dates that move the calendar the hardest: a month end, a year end and a leap day.
var _now = DateTime(2026, 12, 2, 9, 41);

void phase5(
  String name,
  DateTime at,
  Future<void> Function(WidgetTester tester) body, {
  bool skip = false,
}) => testWidgets(skip: skip, name, (tester) async {
  _now = at;
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  try {
    await withClock(Clock(() => _now), () => body(tester));
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
});

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

/// The app on a freshly imported Guest Vault, on the Grimoire.
Future<ProviderContainer> pumpVault(
  WidgetTester tester,
  FakeSystemNotifier system, {
  TestScreen screen = TestScreen.desktop,
  GlobalKey? captureKey,
}) async {
  await pumpVesper(
    tester,
    screen: screen,
    captureKey: captureKey,
    overrides: [systemNotifierProvider.overrideWithValue(system)],
  );
  final container = containerOf(tester);
  await tester.runAsync(() => container.read(seedImporterProvider).importIfEmpty());
  await settle(tester);
  container.read(routerProvider).go('/grimoire');
  await settle(tester);
  return container;
}

ActionItem itemOf(ProviderContainer c, String id) =>
    c.read(shownActionItemsProvider).firstWhere((i) => i.id == id);

Finder inDayPanel(Finder f) => find.descendant(of: find.byType(DayPanel), matching: f);
Finder inTodo(Finder f) => find.descendant(of: find.byType(TodoStream), matching: f);

void main() {
  for (final at in [
    DateTime(2026, 12, 2, 9, 41),
    DateTime(2026, 12, 30, 22, 5),
    DateTime(2028, 2, 27, 7, 0),
  ]) {
    phase5('the concert is on its calendar day beside the flyer ($at)', at, (tester) async {
      final container = await pumpVault(tester, FakeSystemNotifier());
      final concert = itemOf(container, 'task_concert');
      final due = concert.dueDate!.toLocal();
      final expected = DateTime(at.year, at.month, at.day + 2, 20);
      expect(due, expected, reason: 'two days after the day the vault was opened, at 8 PM');
      expect(concert.dueGranularity, DueGranularity.time);

      // The day the calendar shows for it.
      final day = DateTime(expected.year, expected.month, expected.day);
      expect(
        container.read(calendarEntriesProvider)[day]?.map((e) => e.item.id),
        contains('task_concert'),
      );
      container.read(visibleMonthProvider.notifier).show(day);
      container.read(selectedDayProvider.notifier).select(day);
      await settle(tester);

      expect(inDayPanel(find.text('Go to The Quiet Hours concert')), findsOneWidget);
      // Beside the flyer: the source peek carries the flyer's headline.
      expect(
        find.descendant(
          of: inDayPanel(find.byType(SourceCardPeek)),
          matching: find.text('The Quiet Hours at Lantern Hall'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  phase5(
    'completing on the card shows in the Grimoire in the same frame',
    DateTime(2026, 12, 2, 9, 41),
    (tester) async {
      final container = await pumpVault(tester, FakeSystemNotifier());
      final day = DateTime(2026, 12, 4);
      container.read(selectedDayProvider.notifier).select(day);
      container.read(visibleMonthProvider.notifier).show(day);
      await settle(tester);
      expect(inDayPanel(find.text('Go to The Quiet Hours concert')), findsOneWidget);
      expect(inTodo(find.text('Go to The Quiet Hours concert')), findsOneWidget);

      // The card's chip sends this very command (spec 05, Requirement 1).
      final concert = itemOf(container, 'task_concert');
      await container.read(actionItemsControllerProvider.notifier).markDone(concert);
      await tester.pump();

      expect(inDayPanel(find.text('Go to The Quiet Hours concert')), findsNothing);
      // The to-do row stays one beat, finished, and then folds away.
      expect(inTodo(find.text('Go to The Quiet Hours concert')), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(inTodo(find.text('Go to The Quiet Hours concert')), findsNothing);
      expect(itemOf(container, 'task_concert').status, ActionStatus.completed);
      expect(
        container.read(todoGroupsProvider).doneToday.map((i) => i.id),
        contains('task_concert'),
      );
      await settle(tester);
      expect(
        itemOf(container, 'task_concert').status,
        ActionStatus.completed,
        reason: 'and stored',
      );
    },
  );

  phase5(
    'the seeded goal splits into scheduled steps that never overlap anything',
    DateTime(2026, 12, 2, 9, 41),
    (tester) async {
      final container = await pumpVault(tester, FakeSystemNotifier());
      final goal = itemOf(container, 'task_story');
      expect(goal.isGoal, isTrue);
      expect(goal.microSteps, hasLength(4));
      expect(goal.microSteps.every((s) => s.scheduledSlot == null), isTrue);

      expect(inTodo(find.text('4 steps are not on the calendar yet.')), findsOneWidget);
      final button = inTodo(find.text('Schedule steps'));
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await settle(tester);

      final placed = itemOf(container, 'task_story').microSteps;
      final slots = [for (final s in placed) s.scheduledSlot!.toLocal()];
      expect(slots, [
        DateTime(2026, 12, 2, 10),
        DateTime(2026, 12, 3, 9),
        DateTime(2026, 12, 4, 9),
        DateTime(2026, 12, 5, 9),
      ], reason: 'one a day, from the next half hour inside 09:00 to 21:00');
      final busy = SlotFinder.busyFor(
        container.read(shownActionItemsProvider).where((i) => i.id != 'task_story'),
      );
      for (final s in placed) {
        final slot = TimeInterval(
          s.scheduledSlot!,
          s.scheduledSlot!.add(const Duration(minutes: 10)),
        );
        expect(busy.any(slot.overlaps), isFalse);
      }
      // On the calendar and in the to-do stream.
      final entries = container.read(calendarEntriesProvider);
      expect(entries[DateTime(2026, 12, 3)]!.where((e) => e.isStep), hasLength(1));
      expect(container.read(todoGroupsProvider).todaySteps, hasLength(1));
      expect(container.read(todoGroupsProvider).upcomingSteps, hasLength(3));
      expect(tester.takeException(), isNull);
    },
  );

  phase5('the demo notification jumps to its source card', DateTime(2026, 12, 2, 9, 41), (
    tester,
  ) async {
    final system = FakeSystemNotifier(current: SystemPermission.granted);
    final container = await pumpVault(tester, system);

    container.read(routerProvider).go('/settings');
    await settle(tester);
    // The action is the button on the row, not its title.
    final button = find.descendant(
      of: find.ancestor(
        of: find.text('Send a memory-attached notification now'),
        matching: find.byType(SettingsActionRow),
      ),
      matching: find.byType(QuietButton),
    );
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await settle(tester);

    final alert = container.read(sentNotificationsProvider).single;
    expect(alert.title, isNotEmpty);
    expect(alert.contextLine, contains('from your'));
    expect(system.shown.map((e) => e.id), [alert.id]);

    await tester.tap(find.byType(NotificationBell));
    await settle(tester);
    expect(find.text(alert.title), findsOneWidget);
    final jump = find.textContaining('Open: ');
    expect(jump, findsWidgets);
    await tester.tap(jump.first);
    await settle(tester);

    expect(container.read(selectedCardIdProvider), alert.sourceCardId);
    final opened = container.read(allCardsProvider).value!.where((c) => c.id == alert.sourceCardId);
    expect(opened, hasLength(1), reason: 'the card exists in the vault');
    expect(find.byType(NotificationCenterPanel), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 7));
  });
}
