import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Registers the bundled fonts' SIL OFL texts so they appear on the licenses page.
/// (Lucide's license ships inside its package and is picked up automatically.)
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, dir) in const [('Source Serif 4', 'source_serif_4'), ('Inter', 'inter')]) {
      final text = await rootBundle.loadString('assets/fonts/$dir/OFL.txt');
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });
}
