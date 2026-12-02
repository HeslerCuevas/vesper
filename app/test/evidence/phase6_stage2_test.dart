import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/features/compile/selection_controller.dart';
import 'package:vesper/features/notifications/notification_center.dart';
import 'package:vesper/features/notifications/notification_providers.dart';
import 'package:vesper/features/settings/demo_controls.dart';

import '../features/phase5_checkpoint_test.dart' hide main;
import '../support/app_harness.dart';
import '../support/fake_system_notifier.dart';

/// Spec 06 stage 2 evidence: the first-run stream at the three judged sizes, the Astral Sea
/// and the phone Notification Center, on the bundled Guest Vault. Stills are written only when
/// `VESPER_EVIDENCE_DIR` names an output directory:
///
///     cd app
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase6-stage2 flutter test test/evidence/phase6_stage2_test.dart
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

  Future<ProviderContainer> pumpFirstRun(
    WidgetTester tester,
    GlobalKey key, {
    required TestScreen screen,
  }) async {
    await pumpVesper(
      tester,
      screen: screen,
      captureKey: key,
      settings: const SettingsState(welcomeDismissed: false),
      overrides: [systemNotifierProvider.overrideWithValue(FakeSystemNotifier())],
    );
    final container = containerOf(tester);
    await tester.runAsync(() => container.read(seedImporterProvider).importIfEmpty());
    await settle(tester);
    await settle(tester);
    return container;
  }

  for (final screen in TestScreen.values) {
    phase5('first run ${screen.label}', at, (tester) async {
      final key = GlobalKey();
      await pumpFirstRun(tester, key, screen: screen);
      await save(tester, key, 'first-run-${screen.label}.png');
    }, skip: out == null);
  }

  phase5('astral sea', at, (tester) async {
    final key = GlobalKey();
    final container = await pumpFirstRun(tester, key, screen: TestScreen.laptop);
    container.read(routerProvider).go('/astral');
    await settle(tester);
    await settle(tester);
    await save(tester, key, 'astral-sea-1280x720.png');
  }, skip: out == null);

  phase5('astral sea phone', at, (tester) async {
    final key = GlobalKey();
    final container = await pumpFirstRun(tester, key, screen: TestScreen.phone);
    container.read(routerProvider).go('/astral');
    await settle(tester);
    await settle(tester);
    await save(tester, key, 'astral-sea-390x844.png');
  }, skip: out == null);

  for (final screen in [TestScreen.phone, TestScreen.laptop]) {
    phase5('compile bar ${screen.label}', at, (tester) async {
      final key = GlobalKey();
      final container = await pumpFirstRun(tester, key, screen: screen);
      await container.read(settingsProvider.notifier).dismissWelcome();
      final ids = container.read(allCardsProvider).value!.take(3).map((c) => c.id).toList();
      container.read(selectionProvider.notifier).addAll(ids);
      await settle(tester);
      await save(tester, key, 'compile-bar-${screen.label}.png');
    }, skip: out == null);
  }

  phase5('notification center phone', at, (tester) async {
    final key = GlobalKey();
    final container = await pumpFirstRun(tester, key, screen: TestScreen.phone);
    await tester.runAsync(container.read(demoActionsProvider).sendNotification);
    await settle(tester);
    await tester.pump(const Duration(seconds: 7));
    await tester.tap(find.byType(NotificationBell));
    await settle(tester);
    await save(tester, key, 'notification-center-390x844.png');
  }, skip: out == null);
}
