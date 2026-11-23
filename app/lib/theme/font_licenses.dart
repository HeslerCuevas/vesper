import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Registers the bundled fonts' SIL OFL texts so they appear on the licenses page.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, dir) in const [
      ('Newsreader', 'newsreader'),
      ('Inter', 'inter'),
      ('JetBrains Mono', 'jetbrains_mono'),
    ]) {
      final text = await rootBundle.loadString('assets/fonts/$dir/OFL.txt');
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });
}
