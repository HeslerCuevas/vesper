import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/digest/digest_api.dart';
import '../data/digest/digest_applier.dart';
import '../data/digest/local_digest.dart';
import '../data/digest/outbox_repository.dart';
import '../data/digest/outbox_worker.dart';
import '../data/dossiers/dossier_service.dart';
import '../data/threads/contradiction_ingest.dart';
import '../data/threads/memory_connector.dart';
import '../data/threads/thread_weaver.dart';
import '../features/capture/context_stamper.dart' show apiBaseUrlProvider;
import 'providers.dart';

/// Whether the outbox worker runs by itself. Off by default so widget tests can build the
/// whole app without a background digestion changing what they look at; `main` turns it
/// on.
final outboxEnabledProvider = Provider<bool>((ref) => false);

final outboxRepositoryProvider = Provider<OutboxRepository>(
  (ref) => OutboxRepository(ref.watch(databaseProvider)),
);

/// The backend, or null when the build has no `VESPER_API_URL` (fully offline).
final digestApiProvider = Provider<DigestApi?>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return baseUrl.isEmpty ? null : HttpDigestApi(baseUrl: baseUrl);
});

final localDigestProvider = Provider<LocalDigest>(
  (ref) => LocalDigest(ref.watch(cardRepositoryProvider)),
);

/// People Dossiers: built after every digestion, renamed and merged by the user.
final dossierServiceProvider = Provider<DossierService>(
  (ref) => DossierService(ref.watch(databaseProvider)),
);

/// Threads, contradictions and dossiers, grown from every digested card (spec 04, tasks 6 to 8).
final memoryConnectorProvider = Provider<MemoryConnector>(
  (ref) => MemoryConnector(
    weaver: ThreadWeaver(ref.watch(databaseProvider)),
    contradictions: ContradictionIngest(
      ref.watch(databaseProvider),
      ref.watch(cardRepositoryProvider),
    ),
    dossiers: ref.watch(dossierServiceProvider),
  ),
);

final digestApplierProvider = Provider<DigestApplier>(
  (ref) => DigestApplier(
    db: ref.watch(databaseProvider),
    cards: ref.watch(cardRepositoryProvider),
    onOracle: ref.watch(memoryConnectorProvider).onOracle,
  ),
);

/// The one outbox worker. Capturing wakes it; `main` starts it.
final outboxWorkerProvider = Provider<OutboxWorker>((ref) {
  final worker = OutboxWorker(
    outbox: ref.watch(outboxRepositoryProvider),
    cards: ref.watch(cardRepositoryProvider),
    media: ref.watch(mediaStoreProvider),
    applier: ref.watch(digestApplierProvider),
    local: ref.watch(localDigestProvider),
    api: ref.watch(digestApiProvider),
    autoRun: ref.watch(outboxEnabledProvider),
  );
  ref.onDispose(worker.dispose);
  return worker;
});

/// Re-divines when the app comes back to the foreground, which is also when the network
/// has most likely returned.
final outboxLifecycleProvider = Provider<void>((ref) {
  final worker = ref.watch(outboxWorkerProvider);
  final listener = AppLifecycleListener(onResume: worker.redivineAll);
  ref.onDispose(listener.dispose);
});
