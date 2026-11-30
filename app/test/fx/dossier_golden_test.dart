import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/fx/portrait_silhouette.dart';
import 'package:vesper/fx/wax_seal.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper/theme/vesper_theme.dart';

import '../support/golden_support.dart';

/// Goldens for the wax seal and the generated portrait of a People Dossier (spec 04, task 8.2).
/// The scenes use the test font (Ahem), so they match on every platform within the shared
/// edge-jitter tolerance.
void main() {
  setUpAll(useTolerantGoldens);

  Widget scene(Key key, Size size, Widget child) => ProviderScope(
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

  testWidgets('wax seals: four people, four slightly different pressings', (tester) async {
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(420, 120)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      scene(
        key,
        const Size(420, 120),
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            WaxSeal(initial: 'M', seed: 'dossier_marisol', size: 80),
            SizedBox(width: 16),
            WaxSeal(initial: 'T', seed: 'dossier_teo', size: 80),
            SizedBox(width: 16),
            WaxSeal(initial: 'C', seed: 'dossier_carlos', size: 80),
            SizedBox(width: 16),
            WaxSeal(initial: 'A', seed: 'dossier_ana', size: 36),
          ],
        ),
      ),
    );
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/wax_seals.png'));
  });

  testWidgets('portraits: the four hair shapes, flat stone on a round plate', (tester) async {
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(420, 120)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Pick one seed per hair shape so the golden shows every variant.
    final seeds = <int, String>{};
    for (var i = 0; seeds.length < PortraitSilhouette.hairStyles && i < 400; i++) {
      seeds.putIfAbsent(PortraitSilhouette.lookOf('person_$i').hair, () => 'person_$i');
    }
    expect(seeds.length, PortraitSilhouette.hairStyles);
    await tester.pumpWidget(
      scene(
        key,
        const Size(420, 120),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final h in List.generate(PortraitSilhouette.hairStyles, (i) => i)) ...[
              PortraitSilhouette(seed: seeds[h]!, size: 80),
              const SizedBox(width: 16),
            ],
          ],
        ),
      ),
    );
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/portraits.png'));
  });

  test('a portrait is a pure function of its seed', () {
    expect(
      PortraitSilhouette.lookOf('dossier_marisol'),
      PortraitSilhouette.lookOf('dossier_marisol'),
    );
    final hair = {for (var i = 0; i < 40; i++) PortraitSilhouette.lookOf('p$i').hair};
    expect(hair.length, PortraitSilhouette.hairStyles, reason: 'every shape is reachable');
  });

  test('the seal shows the first letter of a name, upper-cased', () {
    expect(WaxSeal.initialOf('marisol vega'), 'M');
    expect(WaxSeal.initialOf('  \u00C1ngela'), '\u00C1');
    expect(WaxSeal.initialOf('42nd Street'), '4');
    expect(WaxSeal.initialOf('   '), '.');
  });
}
