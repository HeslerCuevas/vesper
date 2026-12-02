import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/features/compile/selection_controller.dart';
import 'package:vesper/features/notifications/notification_center.dart';
import 'package:vesper/features/notifications/notification_providers.dart';
import 'package:vesper/features/settings/demo_controls.dart';

import '../features/phase5_checkpoint_test.dart' hide main;
import 'app_harness.dart';
import 'fake_system_notifier.dart';

/// The main screens of Vesper on the bundled Guest Vault, for tests that must look at all of them
/// (accessibility guidelines, the reduced-motion matrix).
enum VaultSurface {
  /// The first-run stream: the welcome strip is up and the first-run order is in force.
  firstRun('/stream'),
  streamAfterWelcome('/stream'),
  grimoire('/grimoire'),
  astral('/astral'),
  dossiers('/dossiers'),
  settings('/settings'),

  /// The Notification Center (a sheet on phones, a popover on wider layouts) with an alert in it.
  notifications('/stream'),

  /// The Compile bar, with three memories picked.
  compileBar('/stream');

  const VaultSurface(this.route);

  final String route;
}

/// Opens [surface] at [screen]. [settings] defaults to the stored state of a fresh install for
/// [VaultSurface.firstRun] and to "welcome dismissed" for every other surface.
Future<ProviderContainer> openSurface(
  WidgetTester tester,
  VaultSurface surface,
  TestScreen screen, {
  SettingsState? settings,
}) async {
  await pumpVesper(
    tester,
    screen: screen,
    settings: settings ?? SettingsState(welcomeDismissed: surface != VaultSurface.firstRun),
    overrides: [systemNotifierProvider.overrideWithValue(FakeSystemNotifier())],
  );
  final container = containerOf(tester);
  await tester.runAsync(() => container.read(seedImporterProvider).importIfEmpty());
  await settle(tester);
  container.read(routerProvider).go(surface.route);
  await settle(tester);
  switch (surface) {
    case VaultSurface.notifications:
      await tester.runAsync(container.read(demoActionsProvider).sendNotification);
      await settle(tester);
      await tester.pump(const Duration(seconds: 7));
      await tester.tap(find.byType(NotificationBell));
      await settle(tester);
    case VaultSurface.astral:
      // The map is charted off the main thread; give it time to arrive.
      await settle(tester);
      await settle(tester);
    case VaultSurface.compileBar:
      final ids = container.read(allCardsProvider).value!.take(3).map((c) => c.id).toList();
      container.read(selectionProvider.notifier).addAll(ids);
      await settle(tester);
    case _:
      break;
  }
  return container;
}
