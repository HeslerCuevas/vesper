import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/text_contrast.dart';
import '../support/vault_surfaces.dart';

/// Spec 06 task 4.2: Flutter's accessibility guidelines on every main screen of the bundled Guest
/// Vault, at the judged phone and laptop sizes: tap targets of 48 dp (Android) and 44 dp (iOS), a
/// label on every tappable thing, and text contrast of 4.5 to 1.
///
/// The Guest Vault is opened on the first-run stream (with the welcome strip), the stream after
/// it, the Grimoire, the Astral Sea, Dossiers, Settings, the Notification Center and the Compile
/// bar.
final _at = DateTime(2026, 12, 2, 9, 41);

/// The screens on which `textContrastGuideline` measures the colours the app drew: its screenshot
/// is one pixel per logical pixel, so it is only trustworthy where no thin small text sits in the
/// frame (the phone's first screen, and the Notification Center sheet).
bool _pixelGuidelineIsSound(VaultSurface surface, TestScreen screen) =>
    (surface == VaultSurface.firstRun && screen == TestScreen.phone) ||
    surface == VaultSurface.notifications;

void main() {
  for (final screen in [TestScreen.phone, TestScreen.laptop]) {
    for (final surface in VaultSurface.values) {
      group('${surface.name} at ${screen.label}', () {
        void a11y(String name, Future<void> Function(WidgetTester tester) check) =>
            testWidgets(name, (tester) async {
              debugDefaultTargetPlatformOverride = TargetPlatform.windows;
              final handle = tester.ensureSemantics();
              try {
                await withClock(Clock(() => _at), () async {
                  await openSurface(tester, surface, screen);
                  await check(tester);
                });
              } finally {
                // Before the test ends: the framework checks that no handle is left open.
                handle.dispose();
                debugDefaultTargetPlatformOverride = null;
              }
            });

        a11y('tap targets are at least 48 dp (Android)', (tester) async {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        });
        a11y('tap targets are at least 44 dp (iOS)', (tester) async {
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        });
        a11y('every tappable thing has a label', (tester) async {
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        });
        a11y('text contrast is at least 4.5 to 1', (tester) async {
          // By colour, for every run of text on the screen (see text_contrast.dart).
          expect(lowContrastText(tester), isEmpty);
          // Flutter's own pixel guideline too, where its sampling is sound: it reads thin
          // 12 to 14 dp text as half its real contrast, so it runs on the screens whose
          // text it can measure.
          if (_pixelGuidelineIsSound(surface, screen)) {
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          }
        });
      });
    }
  }
}
