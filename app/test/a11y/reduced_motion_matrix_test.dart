import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/motion.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';

import 'package:vesper/features/stream/welcome_strip.dart';

import '../support/app_harness.dart';
import '../support/vault_surfaces.dart';

/// Spec 06 task 4.3, Requirement 3.3: with reduced motion on, every surface holds still.
///
/// The matrix is every main surface on the Guest Vault, at the phone and the laptop, for both
/// ways of asking: the platform (`MediaQuery.disableAnimations`, `prefers-reduced-motion` on the
/// web) and the in-app toggle. On each, after the screen has settled:
///
/// - the motion policy is `reduced`;
/// - no ticker or animation is running, so `pumpAndSettle` returns at once (a breathing ember, a
///   drifting mist, a pulsing constellation or a looping shimmer would keep it going until it
///   timed out);
/// - nothing functional is missing: the same text a person reads with motion on is on screen.
///
/// A control run at full motion shows the check can fail: the same screens keep animating.
final _at = DateTime(2026, 12, 2, 9, 41);

enum _Ask { platform, toggle }

/// What a person reads on each surface with motion on, which must still be there with it off: the
/// static equivalent of every effect keeps the information (the ember's countdown, the stream, the
/// constellation count).
final _stillThere = <VaultSurface, Pattern>{
  VaultSurface.firstRun: WelcomeStrip.message,
  VaultSurface.streamAfterWelcome: RegExp('Expires in'),
  VaultSurface.grimoire: 'To do',
  VaultSurface.astral: RegExp(r'\d+ memories in \d+ constellations?\.'),
  VaultSurface.dossiers: RegExp('Dossiers'),
  VaultSurface.settings: RegExp('Reduce motion|Settings', caseSensitive: false),
  VaultSurface.notifications: 'Notifications',
  VaultSurface.compileBar: RegExp(r'\d+ selected'),
};

void main() {
  for (final screen in [TestScreen.phone, TestScreen.laptop]) {
    for (final ask in _Ask.values) {
      for (final surface in VaultSurface.values) {
        testWidgets('${surface.name} at ${screen.label} holds still (${ask.name})', (tester) async {
          debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          if (ask == _Ask.platform) {
            tester.platformDispatcher.accessibilityFeaturesTestValue =
                const FakeAccessibilityFeatures(disableAnimations: true);
            addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          }
          try {
            await withClock(Clock(() => _at), () async {
              final container = await openSurface(
                tester,
                surface,
                screen,
                settings: SettingsState(
                  welcomeDismissed: surface != VaultSurface.firstRun,
                  reducedMotion: ask == _Ask.toggle,
                ),
              );
              // The platform preference reaches the app on the frame after it first builds.
              await tester.pump(const Duration(milliseconds: 100));
              expect(container.read(motionPolicyProvider), MotionPolicy.reduced);

              // Nothing is animating: this would throw "pumpAndSettle timed out" otherwise.
              await tester.pumpAndSettle(
                const Duration(milliseconds: 100),
                EnginePhase.sendSemanticsUpdate,
                const Duration(seconds: 3),
              );
              expect(tester.binding.hasScheduledFrame, isFalse);
              expect(find.byType(VesperShell), findsOneWidget);
              expect(find.textContaining(_stillThere[surface]!), findsWidgets);
            });
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });
      }
    }
  }

  // The control: at full motion, the surfaces that carry an effect do keep animating, so the
  // matrix above is measuring something.
  for (final surface in [VaultSurface.firstRun, VaultSurface.astral]) {
    testWidgets('${surface.name} keeps moving at full motion', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await withClock(Clock(() => _at), () async {
          final container = await openSurface(tester, surface, TestScreen.laptop);
          expect(container.read(motionPolicyProvider), MotionPolicy.full);
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.binding.hasScheduledFrame, isTrue);
        });
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
