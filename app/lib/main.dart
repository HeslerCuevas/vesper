import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'app/vesper_app.dart';
import 'data/db/connection.dart';
import 'data/media/media_files.dart';
import 'data/settings/settings_repository.dart';
import 'fx/mist_veil.dart';
import 'fx/shader_cache.dart';
import 'theme/font_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  final db = openVesperDatabase();
  final settings = await loadSettings(SettingsRepository(db));
  final files = await defaultMediaFileBackend();
  // Compile the mist shader before the first frame; if it fails the cards use the
  // fallback painter and the failure is logged once.
  final shaders = ShaderCache();
  await shaders.preload(VesperShaders.mist);

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(settings),
        mediaFilesProvider.overrideWithValue(files),
        shaderCacheProvider.overrideWithValue(shaders),
      ],
      child: const VesperApp(),
    ),
  );
}
