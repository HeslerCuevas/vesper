import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/theme/noise_background.dart';

void main() {
  test('noise tile is deterministic, opaque grey and centred on mid-grey', () {
    final a = noiseTilePixels(size: 64);
    final b = noiseTilePixels(size: 64);
    expect(a, orderedEquals(b));
    var sum = 0;
    for (var i = 0; i < a.length; i += 4) {
      expect(a[i], a[i + 1]);
      expect(a[i], a[i + 2]);
      expect(a[i + 3], 255);
      sum += a[i];
    }
    final mean = sum / (a.length / 4);
    expect(mean, closeTo(127.5, 8));
  });

  testWidgets('paints the canvas immediately and adds the grain once the tile is ready', (
    tester,
  ) async {
    // Decode the shared tile on the real event loop first; image decoding never
    // completes inside the test's fake-async zone.
    await tester.runAsync(NoiseBackground.tile);
    await tester.pumpWidget(const NoiseBackground(child: SizedBox.expand()));
    NoisePainter painter() =>
        tester.widget<CustomPaint>(find.byType(CustomPaint).first).painter! as NoisePainter;
    expect(painter().intensity, 0.02);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(painter().image, isNotNull);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
