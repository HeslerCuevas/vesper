import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/fx/ghost_card.dart';
import 'package:vesper/fx/phantom_badge.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper/theme/vesper_theme.dart';

import '../support/golden_support.dart';

/// Goldens for the Phantom badge and the Ghost card (spec 04, task 7.2). The scenes use the test
/// font (Ahem), so they are the same on every platform within the shared edge-jitter tolerance.
void main() {
  setUpAll(useTolerantGoldens);

  Widget scene(Key key, Widget child, Size size) => ProviderScope(
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: VesperTheme.dark(),
      home: RepaintBoundary(
        key: key,
        child: SizedBox.fromSize(
          size: size,
          child: ColoredBox(
            color: VesperColors.canvas,
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );

  testWidgets('the badge: one doubled outline in warm stone', (tester) async {
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(240, 120)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      scene(
        key,
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PhantomBadge(size: 64, offset: 6),
            SizedBox(width: 24),
            PhantomBadge(size: 64, offset: 6, emphasized: true),
          ],
        ),
        const Size(240, 120),
      ),
    );
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/phantom_badge.png'));
  });

  testWidgets('the badge at its real size on a card corner', (tester) async {
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(200, 80)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      scene(
        key,
        DecoratedBox(
          decoration: BoxDecoration(
            color: VesperColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: VesperColors.hairline),
          ),
          child: const SizedBox(
            width: 160,
            height: 56,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Padding(padding: EdgeInsets.all(8), child: PhantomBadge()),
            ),
          ),
        ),
        const Size(200, 80),
      ),
    );
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/phantom_badge_on_card.png'));
  });

  testWidgets('the ghost card: both spans side by side over a busy page', (tester) async {
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(560, 380)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VesperTheme.dark(),
          home: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 560,
              height: 380,
              child: Stack(
                children: [
                  // Something behind the ghost, so its see-through surface is visible.
                  Positioned.fill(
                    child: ColoredBox(
                      color: VesperColors.canvas,
                      child: Column(
                        children: [
                          for (var i = 0; i < 8; i++)
                            Container(
                              height: 26,
                              margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                              color: VesperColors.surface,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 40,
                    top: 24,
                    width: 480,
                    child: GhostCard(
                      otherTitle: 'Coffee rule',
                      otherWhen: 'Wednesday, 9:06 AM',
                      nowQuote: GhostQuote(
                        before: 'Honestly, ',
                        span: 'coffee is fine after lunch',
                        after: ' if I sleep well.',
                      ),
                      thenQuote: GhostQuote(
                        before: 'Rule for the month: ',
                        span: 'no coffee after 3 pm',
                        after: '. Sleep comes first.',
                      ),
                      explanation: 'Three weeks ago you decided to stop coffee after 3 pm.',
                      onDismiss: _noop,
                      onResolve: _noop,
                      reducedMotion: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/ghost_card.png'));
  });
}

void _noop() {}
