import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/seed/seed_importer.dart';

import '../support/app_harness.dart';

void main() {
  Future<void> openSettings(WidgetTester tester) async {
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
        .read(routerProvider)
        .go('/settings');
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> letRealWorkFinish(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('Settings offers Reset Guest Vault and asks before doing anything', (tester) async {
    await withClock(Clock.fixed(DateTime(2031, 6, 15, 12)), () async {
      final db = await pumpVesper(tester, screen: TestScreen.laptop);
      await openSettings(tester);
      expect(find.text('Reset Guest Vault'), findsOneWidget);

      // Cancelling leaves the vault empty.
      await tester.tap(find.text('Reset'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Reset the Guest Vault?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Reset the Guest Vault?'), findsNothing);
      final empty = await tester.runAsync(
        () => db.customSelect('SELECT COUNT(*) AS n FROM cards').getSingle(),
      );
      expect(empty!.read<int>('n'), 0);
    });
  });

  testWidgets('confirming restores the sample memories', (tester) async {
    await withClock(Clock.fixed(DateTime(2031, 6, 15, 12)), () async {
      final db = await pumpVesper(tester, screen: TestScreen.laptop);
      await openSettings(tester);

      await tester.tap(find.text('Reset'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Reset')));
      await tester.pump(const Duration(milliseconds: 300));
      await letRealWorkFinish(tester);

      final count = await tester.runAsync(
        () => db.customSelect('SELECT COUNT(*) AS n FROM cards').getSingle(),
      );
      expect(count!.read<int>('n'), greaterThanOrEqualTo(24));
      expect(find.text('The Guest Vault is back as it was.'), findsOneWidget);
    });
  });

  test('the outcome names are the three the settings copy handles', () {
    expect(SeedOutcome.values, hasLength(3));
  });
}
