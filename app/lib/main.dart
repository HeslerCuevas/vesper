import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'app/vesper_app.dart';
import 'data/db/connection.dart';
import 'data/media/media_files.dart';
import 'data/settings/settings_repository.dart';
import 'theme/font_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  final db = openVesperDatabase();
  final settings = await loadSettings(SettingsRepository(db));
  final files = await defaultMediaFileBackend();

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(settings),
        mediaFilesProvider.overrideWithValue(files),
      ],
      child: const VesperApp(),
    ),
  );
}
