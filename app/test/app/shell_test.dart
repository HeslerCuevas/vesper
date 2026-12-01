import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/motion.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/bottom_nav.dart';
import 'package:vesper/app/shell/icon_rail.dart';
import 'package:vesper/app/shell/sidebar.dart';
import 'package:vesper/app/summon_palette.dart';
import 'package:vesper/data/settings/settings_repository.dart';
import 'package:vesper/features/grimoire/grimoire_screen.dart';

import '../support/app_harness.dart';

void main() {
  const scales = [1.0, 1.3];

  for (final scale in scales) {
    group('shell at ${scale}x text', () {
      testWidgets('390x844 uses the bottom bar and no overflow', (tester) async {
        await pumpVesper(tester, screen: TestScreen.phone, textScale: scale);
        expect(find.byType(VesperBottomNav), findsOneWidget);
        expect(find.byType(VesperIconRail), findsNothing);
        expect(find.byType(VesperSidebar), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('1280x720 uses the sidebar and no overflow', (tester) async {
        await pumpVesper(tester, screen: TestScreen.laptop, textScale: scale);
        expect(find.byType(VesperSidebar), findsOneWidget);
        expect(find.byType(VesperBottomNav), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('1440x900 uses the sidebar and no overflow', (tester) async {
        await pumpVesper(tester, screen: TestScreen.desktop, textScale: scale);
        expect(find.byType(VesperSidebar), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('a tablet width uses the icon rail', (tester) async {
    await pumpVesper(tester, screen: TestScreen.phone);
    tester.view.physicalSize = const Size(800, 1000);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(VesperIconRail), findsOneWidget);
    expect(find.byType(VesperBottomNav), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the bottom bar has the four destinations and no archive', (tester) async {
    await pumpVesper(tester, screen: TestScreen.phone);
    for (final label in ['Stream', 'Grimoire', 'Astral Sea', 'Dossiers']) {
      expect(
        find.descendant(of: find.byType(VesperBottomNav), matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.textContaining('Archive'), findsNothing);
  });

  testWidgets('tapping a destination switches branch', (tester) async {
    await pumpVesper(tester, screen: TestScreen.phone);
    await tester.tap(
      find.descendant(of: find.byType(VesperBottomNav), matching: find.text('Grimoire')),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(GrimoireScreen), findsOneWidget);
  });

  group('shortcuts', () {
    testWidgets('Ctrl+K opens the Summon palette and Esc closes it', (tester) async {
      await pumpVesper(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SummonPalette), findsOneWidget);
      expect(find.text('Quick capture'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SummonPalette), findsNothing);
    });

    testWidgets('G then T jumps to the Grimoire', (tester) async {
      await pumpVesper(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyG, character: 'g');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT, character: 't');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(GrimoireScreen), findsOneWidget);
    });

    testWidgets('Esc clears the selected card', (tester) async {
      await pumpVesper(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperSidebar)));
      container.read(selectedCardIdProvider.notifier).select('abc');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(container.read(selectedCardIdProvider), isNull);
    });
  });

  group('settings', () {
    testWidgets('toggles persist to the local settings table', (tester) async {
      final db = await pumpVesper(tester, screen: TestScreen.phone);
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperBottomNav)));
      container.read(routerProvider).go('/settings');
      await tester.pump(const Duration(milliseconds: 400));

      final switches = find.byType(Switch);
      expect(switches, findsNWidgets(2));
      await tester.tap(switches.at(0));
      await tester.tap(switches.at(1));
      await tester.pump(const Duration(milliseconds: 100));

      final repo = SettingsRepository(db);
      expect(await tester.runAsync(() => repo.getBool(SettingKeys.audioOn)), isTrue);
      expect(await tester.runAsync(() => repo.getBool(SettingKeys.reducedMotion)), isTrue);
    });

    testWidgets('sound is off by default', (tester) async {
      await pumpVesper(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperSidebar)));
      expect(container.read(settingsProvider).audioOn, isFalse);
    });
  });

  group('motion policy', () {
    testWidgets('the in-app toggle reduces motion', (tester) async {
      await pumpVesper(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperSidebar)));
      expect(container.read(motionPolicyProvider), MotionPolicy.full);
      await tester.runAsync(
        () => container.read(settingsProvider.notifier).setReducedMotion(value: true),
      );
      expect(container.read(motionPolicyProvider), MotionPolicy.reduced);
    });

    testWidgets('the platform preference reduces motion', (tester) async {
      await pumpVesper(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperSidebar)));
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pump();
      await tester.pump();
      expect(container.read(motionPolicyProvider), MotionPolicy.reduced);
    });

    testWidgets('a saved setting starts the app reduced', (tester) async {
      await pumpVesper(tester, settings: const SettingsState(reducedMotion: true));
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperSidebar)));
      expect(container.read(motionPolicyProvider), MotionPolicy.reduced);
    });
  });
}
