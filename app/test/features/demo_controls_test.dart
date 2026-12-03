import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/notifications/system_notifier.dart';
import 'package:vesper/features/notifications/notification_providers.dart';
import 'package:vesper/features/serendipity/serendipity_providers.dart';
import 'package:vesper/features/settings/demo_controls.dart';
import 'package:vesper/features/settings/settings_action_row.dart';
import 'package:vesper/theme/quiet_button.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/fake_system_notifier.dart';

/// Spec 05 task 6: the Seance Demo Controls run the real code paths on the bundled Guest Vault.
// Wednesday, Dec 2 2026, 9:00 AM local.
var _now = DateTime(2026, 12, 2, 9);

void demo(String name, Future<void> Function(WidgetTester tester) body) =>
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

Future<FakeSystemNotifier> pumpSettings(WidgetTester tester) async {
  final system = FakeSystemNotifier(current: SystemPermission.granted);
  await pumpVesper(tester, overrides: [systemNotifierProvider.overrideWithValue(system)]);
  final container = containerOf(tester);
  await tester.runAsync(() => container.read(seedImporterProvider).importIfEmpty());
  await settle(tester);
  container.read(routerProvider).go('/settings');
  await settle(tester);
  return system;
}

Future<void> press(WidgetTester tester, String label) async {
  // The action is the row's button, not its title.
  final target = find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(SettingsActionRow)),
    matching: find.byType(QuietButton),
  );
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

void main() {
  demo('Settings shows the four controls under Seance Demo Controls', (tester) async {
    await pumpSettings(tester);
    expect(find.text('S\u00e9ance Demo Controls'), findsOneWidget);
    for (final label in [
      'Send a memory-attached notification now',
      'Create a note that expires in 60 seconds',
      'Run Serendipity Shuffle',
      'Trigger Memory Echo',
    ]) {
      await tester.ensureVisible(find.text(label));
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(tester.takeException(), isNull);
  });

  demo('"Send a memory-attached notification now" stores a sent alert about a real memory', (
    tester,
  ) async {
    final system = await pumpSettings(tester);
    await press(tester, 'Send a memory-attached notification now');
    final container = containerOf(tester);
    final sent = container.read(sentNotificationsProvider);
    expect(sent, hasLength(1));
    final alert = sent.single;
    expect(alert.type, NotificationType.deadline);
    expect(alert.dedupeKey, startsWith('demo:'));
    expect(alert.contextLine, contains('from your'));
    expect(
      (await tester.runAsync(() => container.read(cardRepositoryProvider).get(alert.sourceCardId)))!
          .id,
      alert.sourceCardId,
      reason: 'it points at a memory in the vault',
    );
    expect(container.read(unreadNotificationCountProvider), 1);
    expect(system.shown.map((e) => e.id), [alert.id], reason: 'and went to the system alerts');
    expect(find.textContaining('Sent: '), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
  });

  demo('"Create a note that expires in 60 seconds" makes a real note the sweeper dissolves', (
    tester,
  ) async {
    await pumpSettings(tester);
    final container = containerOf(tester);
    final repo = container.read(cardRepositoryProvider);
    await press(tester, 'Create a note that expires in 60 seconds');

    final cards = await tester.runAsync(() => repo.watchAll().first);
    final note = cards!.singleWhere(
      (c) => (c.rawInputs.first.text ?? '').startsWith('Temporary demo note'),
    );
    expect(note.expiresAt, _now.toUtc().add(const Duration(seconds: 60)));
    expect(note.rawInputs.first.text, DemoActions.noteText);

    // A minute later the sweeper's own query finds it due. (The sweep and the Ash Dissolve have
    // their own tests; here it is enough that the demo note is the kind of card they act on.)
    final due = await tester.runAsync(
      () => repo.expiredAsOf(_now.add(const Duration(seconds: 61))),
    );
    expect(due!.map((d) => d.id), contains(note.id));
    expect(await tester.runAsync(() => repo.expiredAsOf(_now)), isEmpty, reason: 'not yet due');
  });

  demo('"Run Serendipity Shuffle" draws another pairing through the real picker', (tester) async {
    await pumpSettings(tester);
    final container = containerOf(tester);
    await tester.runAsync(() => container.read(serendipityProvider.future));
    final before = container.read(serendipityProvider).value;
    expect(before, isNotNull, reason: 'the Guest Vault has an old and a new memory to pair');
    await press(tester, 'Run Serendipity Shuffle');
    expect(find.textContaining('Shuffled.'), findsOneWidget);
    expect(container.read(serendipityProvider).value, isNotNull);
  });

  demo('"Trigger Memory Echo" makes a digest with the real builder, for the bell only', (
    tester,
  ) async {
    final system = await pumpSettings(tester);
    await press(tester, 'Trigger Memory Echo');
    final container = containerOf(tester);
    final digests = [
      for (final e in container.read(sentNotificationsProvider))
        if (e.type == NotificationType.resurfaceDigest) e,
    ];
    expect(digests, hasLength(1));
    expect(digests.single.relatedCardIds!.length, greaterThanOrEqualTo(3));
    expect(find.textContaining('Echo sent to the bell'), findsOneWidget);
    expect(system.shown, isEmpty);
    await tester.pump(const Duration(seconds: 7));
  });
}
