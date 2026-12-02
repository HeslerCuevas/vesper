import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/digest_providers.dart';
import 'app/providers.dart';
import 'app/vesper_app.dart';
import 'data/db/connection.dart';
import 'data/media/media_files.dart';
import 'data/settings/settings_repository.dart';
import 'features/expiry/expiry_providers.dart';
import 'features/notifications/notification_providers.dart';
import 'fx/mist_veil.dart';
import 'fx/shader_cache.dart';
import 'perf/perf_harness.dart';
import 'theme/font_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  if (vesperPerf && perfScene == 'baseline') {
    runApp(const PerfBaselineApp());
    unawaited(PerfRun(null).start());
    return;
  }

  final db = openVesperDatabase();
  // Compile the mist and ash shaders before the first frame; if one fails the cards use the
  // fallback painter and the failure is logged once.
  final shaders = ShaderCache();
  // The four pieces of start-up work do not depend on each other, so they run side by side:
  // the first frame waits for the slowest of them, not for their sum.
  final (settings, files, _, _) = await (
    loadSettings(SettingsRepository(db)),
    defaultMediaFileBackend(),
    shaders.preload(VesperShaders.mist),
    shaders.preload(VesperShaders.ash),
  ).wait;

  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialSettingsProvider.overrideWithValue(settings),
      mediaFilesProvider.overrideWithValue(files),
      shaderCacheProvider.overrideWithValue(shaders),
      outboxEnabledProvider.overrideWithValue(true),
    ],
  );

  // First run: an empty vault gets the bundled Guest Vault, with no sign-up. A failure
  // is logged and leaves an empty vault; the app still works.
  await container.read(seedImporterProvider).importIfEmpty();

  if (vesperPerf) await seedPerfCards(container);

  runApp(UncontrolledProviderScope(container: container, child: const VesperApp()));

  // Digestion resumes where a restart left it, and keeps draining in the background.
  container.read(outboxLifecycleProvider);
  unawaited(container.read(outboxWorkerProvider).start());

  // Smart Expiry: dissolve what expired while the app was closed, then keep a timer aimed
  // at the next expiry. Coming back to the foreground sweeps again.
  container.read(expirySweeperLifecycleProvider);
  unawaited(container.read(expirySweeperProvider).start());
  // Alerts: plan deadlines and expiries, raise each at its time, make a Memory Echo digest
  // when one is due, and open the memory when a system alert is tapped.
  container.read(notificationRuntimeProvider).start();
  if (vesperPerf) unawaited(PerfRun(container).start());
}
