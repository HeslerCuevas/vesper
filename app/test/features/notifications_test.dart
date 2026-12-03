import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/sound_toggle.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/notifications/notification_repository.dart';
import 'package:vesper/data/notifications/system_notifier.dart';
import 'package:vesper/features/compile/selection_controller.dart';
import 'package:vesper/features/notifications/notification_center.dart';
import 'package:vesper/features/notifications/notification_providers.dart';
import 'package:vesper/features/notifications/notification_toast.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/fake_system_notifier.dart';

/// Spec 05 task 4: the bell and the Notification Center, the foreground toast at the alert's
/// time, and permission for alerts outside the app asked for from the bell only.
var _now = DateTime(2026, 12, 2, 9);

void notified(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      _now = DateTime(2026, 12, 2, 9);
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

/// A vault with two memories and these alerts: an older and a newer deadline alert that are
/// sent, one still ahead, and a Memory Echo digest.
Future<(VesperDatabase, FakeSystemNotifier)> pumpAlerts(
  WidgetTester tester, {
  TestScreen screen = TestScreen.desktop,
  SystemPermission permission = SystemPermission.notAsked,
  bool withDigest = false,
  bool start = false,
}) async {
  final db = memoryDatabase();
  final system = FakeSystemNotifier(current: permission);
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), [
      makeCard(
        'flyer',
        createdAt: DateTime(2026, 11, 28, 18),
        headline: 'Concert flyer',
        text: 'Lantern Hall, Dec 4.',
      ),
      makeCard('a', createdAt: DateTime(2026, 11, 29, 18), headline: 'Design link A', text: 'a'),
      makeCard('b', createdAt: DateTime(2026, 11, 30, 18), headline: 'Design link B', text: 'b'),
      makeCard('c', createdAt: DateTime(2026, 12, 1, 18), headline: 'Design link C', text: 'c'),
    ]);
    final repo = NotificationRepository(db);
    await repo.insert(
      dedupeKey: 'test:old',
      type: NotificationType.deadline,
      title: 'Older alert',
      contextLine: 'Due yesterday, from your note on Nov 28',
      sourceCardId: 'a',
      at: DateTime(2026, 12, 1, 9),
    );
    await repo.insert(
      dedupeKey: 'test:new',
      type: NotificationType.deadline,
      title: 'Go to the concert',
      contextLine: 'Due tomorrow at 8:00 PM, from your screenshot on Nov 28',
      sourceCardId: 'flyer',
      at: DateTime(2026, 12, 2, 8),
    );
    await repo.insert(
      dedupeKey: 'test:later',
      type: NotificationType.deadline,
      title: 'Not yet sent',
      contextLine: 'Due in 1 hour',
      sourceCardId: 'b',
      at: DateTime(2026, 12, 2, 12),
    );
    if (withDigest) {
      await repo.insert(
        dedupeKey: 'resurface_digest:2026-12-02',
        type: NotificationType.resurfaceDigest,
        title: 'You saved 3 notes about design this week',
        contextLine: 'Review them, or compile them into one document.',
        sourceCardId: 'c',
        relatedCardIds: ['c', 'b', 'a'],
        at: DateTime(2026, 12, 2, 8, 30),
      );
    }
  });
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    overrides: [systemNotifierProvider.overrideWithValue(system)],
  );
  await settle(tester);
  if (start) {
    containerOf(tester).read(notificationRuntimeProvider).start();
    await settle(tester);
  }
  return (db, system);
}

Future<void> openBell(WidgetTester tester) async {
  await tester.tap(find.byType(NotificationBell));
  await settle(tester);
}

void main() {
  notified('launch never asks for permission, and nothing asks until the bell button is pressed', (
    tester,
  ) async {
    final (_, system) = await pumpAlerts(tester, start: true);
    expect(system.requests, 0, reason: 'not on launch');

    await openBell(tester);
    expect(find.text('Enable browser alerts'), findsOneWidget);
    expect(system.requests, 0, reason: 'opening the center does not ask either');

    await tester.tap(find.text('Enable browser alerts'));
    await settle(tester);
    expect(system.requests, 1);
    expect(find.text('Enable browser alerts'), findsNothing, reason: 'granted: the button is gone');
    expect(tester.takeException(), isNull);
  });

  notified('a refusal leaves a quiet hint and keeps every alert in the app', (tester) async {
    final (_, system) = await pumpAlerts(tester);
    system.answer = SystemPermission.denied;
    await openBell(tester);
    await tester.tap(find.text('Enable browser alerts'));
    await settle(tester);
    expect(find.textContaining('Alerts outside the app are off'), findsOneWidget);
    expect(find.text('Go to the concert'), findsOneWidget, reason: 'still listed in the app');
  });

  notified('the bell counts the unread alerts that were sent, and not those still ahead', (
    tester,
  ) async {
    await pumpAlerts(tester);
    final bell = find.bySemanticsLabel('Notifications, 2 unread');
    expect(bell, findsOneWidget);
    expect(
      find.descendant(of: find.byType(NotificationBell), matching: find.text('2')),
      findsOneWidget,
    );
  });

  notified('the center lists newest first with the context line and a way to the memory', (
    tester,
  ) async {
    await pumpAlerts(tester);
    await openBell(tester);
    final newest = tester.getTopLeft(find.text('Go to the concert')).dy;
    final oldest = tester.getTopLeft(find.text('Older alert')).dy;
    expect(newest, lessThan(oldest), reason: 'newest first');
    expect(find.text('Not yet sent'), findsNothing);
    expect(find.text('Due tomorrow at 8:00 PM, from your screenshot on Nov 28'), findsOneWidget);
    expect(find.text('Open: Concert flyer'), findsOneWidget);
  });

  notified('the jump link opens the source memory and marks the alert read', (tester) async {
    await pumpAlerts(tester);
    await openBell(tester);
    await tester.tap(find.text('Open: Concert flyer'));
    await settle(tester);
    expect(containerOf(tester).read(selectedCardIdProvider), 'flyer');
    expect(find.byType(NotificationCenterPanel), findsNothing, reason: 'the center closed');
    expect(find.bySemanticsLabel('Notifications, 1 unread'), findsOneWidget);
  });

  notified('Mark all read clears the badge', (tester) async {
    await pumpAlerts(tester);
    await openBell(tester);
    await tester.tap(find.text('Mark all read'));
    await settle(tester);
    expect(find.bySemanticsLabel('Notifications'), findsWidgets);
    expect(containerOf(tester).read(unreadNotificationCountProvider), 0);
  });

  notified('an alert that comes due while the app is open raises a toast and a system alert', (
    tester,
  ) async {
    final (db, system) = await pumpAlerts(
      tester,
      permission: SystemPermission.granted,
      start: true,
    );
    expect(find.byType(NotificationToastHost), findsOneWidget);
    expect(find.text('Soon'), findsNothing);

    await tester.runAsync(
      () => NotificationRepository(db).insert(
        dedupeKey: 'test:soon',
        type: NotificationType.deadline,
        title: 'Soon',
        contextLine: 'Due in 1 hour, from your note on Nov 28',
        sourceCardId: 'flyer',
        at: DateTime(2026, 12, 2, 9, 0, 20),
      ),
    );
    await settle(tester);
    expect(find.text('Soon'), findsNothing, reason: 'its time has not come');

    _now = DateTime(2026, 12, 2, 9, 0, 25);
    await tester.pump(const Duration(seconds: 21));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Soon'), findsOneWidget, reason: 'the toast');
    expect(find.text('Due in 1 hour, from your note on Nov 28'), findsWidgets);
    expect(system.shown.map((e) => e.title), contains('Soon'));

    // Tapping it opens the memory and closes the toast.
    await tester.tap(find.bySemanticsLabel('Open: Soon'));
    await settle(tester);
    expect(containerOf(tester).read(selectedCardIdProvider), 'flyer');
    expect(containerOf(tester).read(toastProvider), isNull);

    await tester.pump(const Duration(seconds: 7));
  });

  notified('alerts that were already sent when the app opened are history, not toasts', (
    tester,
  ) async {
    await pumpAlerts(tester, start: true);
    expect(containerOf(tester).read(toastProvider), isNull);
    expect(find.text('Go to the concert'), findsNothing);
  });

  notified('a Memory Echo digest offers Review and Compile, and never a system alert', (
    tester,
  ) async {
    final (_, system) = await pumpAlerts(
      tester,
      permission: SystemPermission.granted,
      withDigest: true,
    );
    await openBell(tester);
    expect(find.text('You saved 3 notes about design this week'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('Compile'), findsOneWidget);
    expect(system.shown, isEmpty);

    await tester.tap(find.text('Review'));
    await settle(tester);
    final results = containerOf(tester).read(searchControllerProvider).results;
    expect([for (final r in results) r.cardId], ['c', 'b', 'a']);
  });

  notified('Compile picks the digest memories for Compile', (tester) async {
    await pumpAlerts(tester, withDigest: true);
    await openBell(tester);
    await tester.tap(find.text('Compile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(containerOf(tester).read(selectionProvider), ['c', 'b', 'a']);
    // Close the result sheet that Compile opened (no network in tests).
    await settle(tester);
  });

  notified('390x844: the bell sits at the top and opens the center as a sheet', (tester) async {
    await pumpAlerts(tester, screen: TestScreen.phone);
    expect(find.byType(NotificationBell), findsOneWidget);
    // The bell is in the Stream's own top bar, in one row with Sound, Search and Settings and
    // clear of them, 8 dp apart at least.
    Finder button(String label) =>
        find.byWidgetPredicate((w) => w is QuietIconButton && w.label == label);
    final row = [
      tester.getRect(find.byType(SoundToggle)),
      tester.getRect(find.byType(NotificationBell)),
      tester.getRect(button('Search')),
      tester.getRect(button('Settings')),
    ];
    expect(tester.getTopRight(find.byType(NotificationBell)).dx, greaterThan(200));
    for (var i = 0; i < row.length - 1; i++) {
      expect(row[i].overlaps(row[i + 1]), isFalse, reason: '${row[i]} vs ${row[i + 1]}');
      expect(row[i + 1].left - row[i].right, greaterThanOrEqualTo(8 - 0.01));
      expect(row[i].center.dy, closeTo(row[0].center.dy, 8), reason: 'one aligned row');
    }
    await openBell(tester);
    expect(find.byType(NotificationCenterPanel), findsOneWidget);
    expect(find.text('Go to the concert'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  notified('1280x720: the bell is in the sidebar header', (tester) async {
    await pumpAlerts(tester, screen: TestScreen.laptop);
    expect(find.byType(NotificationBell), findsOneWidget);
    expect(tester.getTopLeft(find.byType(NotificationBell)).dx, lessThan(232));
  });

  notified('the runtime makes a Memory Echo on start and shows it in the app only', (tester) async {
    final db = memoryDatabase();
    final system = FakeSystemNotifier(current: SystemPermission.granted);
    await tester.runAsync(() async {
      await storeAll(CardRepository(db, MediaStore(db)), [
        for (final (i, id) in ['a', 'b', 'c'].indexed)
          makeCard(
            id,
            createdAt: DateTime(2026, 12, 1 - i, 12),
            headline: 'Design link $id',
            text: 'https://example.com/$id',
          ).copyWith(topicTags: ['ui design']),
      ]);
    });
    await pumpVesper(
      tester,
      database: db,
      overrides: [systemNotifierProvider.overrideWithValue(system)],
    );
    await settle(tester);
    containerOf(tester).read(notificationRuntimeProvider).start();
    await settle(tester);
    await settle(tester);

    final all = containerOf(tester).read(allNotificationsProvider).value!;
    expect(all.map((e) => e.type), [NotificationType.resurfaceDigest]);
    expect(
      containerOf(tester).read(toastProvider)?.title,
      'You saved 3 notes about ui design this week',
    );
    expect(system.shown, isEmpty, reason: 'a Memory Echo is never a system alert');
    expect(system.scheduled, isEmpty);
    await tester.pump(const Duration(seconds: 7));
  });
}
