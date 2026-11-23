import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// NFR-07: every bundled font ships with its OFL license and loads from assets
/// (never fetched at runtime).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const families = {
    'Newsreader': [
      'assets/fonts/newsreader/Newsreader16pt-Regular.ttf',
      'assets/fonts/newsreader/Newsreader16pt-Italic.ttf',
      'assets/fonts/newsreader/Newsreader16pt-Medium.ttf',
      'assets/fonts/newsreader/Newsreader16pt-SemiBold.ttf',
    ],
    'Inter': [
      'assets/fonts/inter/Inter-Regular.ttf',
      'assets/fonts/inter/Inter-Medium.ttf',
      'assets/fonts/inter/Inter-SemiBold.ttf',
    ],
    'JetBrains Mono': [
      'assets/fonts/jetbrains_mono/JetBrainsMono-Regular.ttf',
      'assets/fonts/jetbrains_mono/JetBrainsMono-Medium.ttf',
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

  for (final dir in ['newsreader', 'inter', 'jetbrains_mono']) {
    test('$dir ships its SIL OFL license', () async {
      final text = await rootBundle.loadString('assets/fonts/$dir/OFL.txt');
      expect(text, contains('SIL OPEN FONT LICENSE'));
    });
  }
}
