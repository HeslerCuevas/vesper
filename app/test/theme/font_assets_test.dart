import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// NFR-07: every bundled font ships with its OFL license and loads from assets
/// (never fetched at runtime). Source Serif 4 and Inter are the only families; no
/// monospace font is bundled.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const families = {
    'Source Serif 4': [
      'assets/fonts/source_serif_4/SourceSerif4-Regular.ttf',
      'assets/fonts/source_serif_4/SourceSerif4-Medium.ttf',
      'assets/fonts/source_serif_4/SourceSerif4-It.ttf',
    ],
    'Inter': [
      'assets/fonts/inter/Inter-Regular.ttf',
      'assets/fonts/inter/Inter-Medium.ttf',
      'assets/fonts/inter/Inter-SemiBold.ttf',
    ],
  };

  for (final MapEntry(key: family, value: assets) in families.entries) {
    test('$family loads from bundled assets', () async {
      final loader = FontLoader(family);
      for (final asset in assets) {
        final data = await rootBundle.load(asset);
        expect(data.lengthInBytes, greaterThan(50 * 1024), reason: asset);
        loader.addFont(Future.value(data));
      }
      await loader.load();
    });
  }

  for (final dir in ['source_serif_4', 'inter']) {
    test('$dir ships its SIL OFL license', () async {
      final text = await rootBundle.loadString('assets/fonts/$dir/OFL.txt');
      expect(text, anyOf(contains('SIL OPEN FONT LICENSE'), contains('SIL Open Font License')));
    });
  }

  test('the removed families are really gone from the bundle', () async {
    for (final gone in ['assets/fonts/newsreader/OFL.txt', 'assets/fonts/jetbrains_mono/OFL.txt']) {
      Object? error;
      try {
        await rootBundle.load(gone);
      } on Object catch (e) {
        error = e;
      }
      expect(error, isNotNull, reason: '$gone should not be bundled any more');
    }
  });
}
