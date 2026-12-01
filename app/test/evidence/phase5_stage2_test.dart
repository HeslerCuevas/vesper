import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/data/notifications/system_notifier.dart';
import 'package:vesper/features/grimoire/grimoire_providers.dart';
import 'package:vesper/features/notifications/notification_center.dart';
import 'package:vesper/features/notifications/notification_providers.dart';
import 'package:vesper/features/settings/demo_controls.dart';

import '../features/phase5_checkpoint_test.dart' hide main;
import '../support/app_harness.dart';
import '../support/fake_system_notifier.dart';

/// Spec 05 stage 2 evidence: the Micro-Step Splitter, the Notification Center, the foreground
/// toast, the Memory Echo digest and the Seance Demo Controls, on the bundled Guest Vault. Stills
/// are written only when `VESPER_EVIDENCE_DIR` names an output directory:
///
///     cd app
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase5-stage2 flutter test test/evidence/phase5_stage2_test.dart
void main() {
  final out = Platform.environment['VESPER_EVIDENCE_DIR'];
  final at = DateTime(2026, 12, 2, 9, 41);

  Future<void> save(WidgetTester tester, GlobalKey key, String path) async {
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$path')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> bringIntoView(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
  }

  Future<void> showSettings(WidgetTester tester, ProviderContainer container) async {
    container.read(routerProvider).go('/settings');
    await settle(tester);
  }

  phase5('steps', at, (tester) async {
    final key = GlobalKey();
    final container = await pumpVault(tester, FakeSystemNotifier(), captureKey: key);
    final goal = find.text('4 steps are not on the calendar yet.');
    await bringIntoView(tester, goal);
    await settle(tester);
    await save(tester, key, 'splitter-proposed-1440x900.png');

    await tester.tap(find.text('Schedule steps'));
    await settle(tester);
    container.read(selectedDayProvider.notifier).select(DateTime(2026, 12, 3));
    await bringIntoView(tester, find.text('Reread the last page you wrote').first);
    await settle(tester);
    await save(tester, key, 'splitter-scheduled-1440x900.png');

    container.read(selectedDayProvider.notifier).select(DateTime(2026, 12, 4));
    container.read(visibleMonthProvider.notifier).show(DateTime(2026, 12, 4));
    await settle(tester);
    await save(tester, key, 'grimoire-concert-day-1440x900.png');
  }, skip: out == null);

  phase5('steps phone', at, (tester) async {
    final key = GlobalKey();
    await pumpVault(tester, FakeSystemNotifier(), screen: TestScreen.phone, captureKey: key);
    final goal = find.text('4 steps are not on the calendar yet.');
    await bringIntoView(tester, goal);
    await settle(tester);
    await save(tester, key, 'splitter-proposed-390x844.png');
  }, skip: out == null);

  phase5('alerts', at, (tester) async {
    final key = GlobalKey();
    final system = FakeSystemNotifier();
    final container = await pumpVault(tester, system, captureKey: key);
    // The runtime makes the first Memory Echo on start; let its toast go before the stills.
    container.read(notificationRuntimeProvider).start();
    await settle(tester);
    await tester.pump(const Duration(seconds: 7));
    await showSettings(tester, container);
    await save(tester, key, 'demo-controls-1440x900.png');

    await bringIntoView(tester, find.text('Send a memory-attached notification now'));
    await tester.tap(find.text('Send a memory-attached notification now'));
    await settle(tester);
    await save(tester, key, 'notification-toast-1440x900.png');

    await bringIntoView(tester, find.text('Trigger Memory Echo'));
    await tester.tap(find.text('Trigger Memory Echo'));
    await settle(tester);
    await tester.tap(find.byType(NotificationBell));
    await settle(tester);
    await save(tester, key, 'notification-center-1440x900.png');
    expect(container.read(sentNotificationsProvider).length, greaterThanOrEqualTo(2));
    await tester.tapAt(const Offset(1200, 700));
    await settle(tester);
    await tester.pump(const Duration(seconds: 7));
  }, skip: out == null);

  phase5('alerts phone', at, (tester) async {
    final key = GlobalKey();
    final system = FakeSystemNotifier(current: SystemPermission.notAsked);
    final container = await pumpVault(tester, system, screen: TestScreen.phone, captureKey: key);
    await tester.runAsync(container.read(demoActionsProvider).sendNotification);
    await settle(tester);
    await tester.pump(const Duration(seconds: 7));
    await tester.tap(find.byType(NotificationBell));
    await settle(tester);
    await save(tester, key, 'notification-center-390x844.png');
  }, skip: out == null);
}
