import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

import 'vesper_database.dart';

/// Where the vault actually lives on this device.
enum StorageBackend {
  /// Native SQLite file (Android, iOS).
  native,

  /// Origin Private File System (fast, durable; Chromium needs COOP/COEP).
  opfs,

  /// IndexedDB-backed virtual file system (durable).
  indexedDb,

  /// Nothing persistent was available: the vault lives only in this tab.
  memory;

  bool get isPersistent => this != memory;
}

/// Maps drift's chosen web implementation to a [StorageBackend].
StorageBackend backendForWasm(WasmStorageImplementation implementation) => switch (implementation) {
  WasmStorageImplementation.opfsShared ||
  WasmStorageImplementation.opfsLocks => StorageBackend.opfs,
  WasmStorageImplementation.sharedIndexedDb ||
  WasmStorageImplementation.unsafeIndexedDb => StorageBackend.indexedDb,
  WasmStorageImplementation.inMemory => StorageBackend.memory,
};

/// Reports which backend the open database ended up on. The shell shows a
/// non-blocking "Your vault isn't being saved in this browser" banner when it is
/// [StorageBackend.memory] (spec 01 design §Error handling).
final ValueNotifier<StorageBackend> storageBackend = ValueNotifier(
  kIsWeb ? StorageBackend.indexedDb : StorageBackend.native,
);

/// Opens the vault: native SQLite on mobile; on the web sqlite3 WASM in a worker,
/// preferring OPFS, then IndexedDB, then memory (drift picks the best available).
/// `sqlite3.wasm` and `drift_worker.js` ship in `app/web/` (from the drift-2.35.4 release).
VesperDatabase openVesperDatabase({String name = 'vesper_vault'}) =>
    VesperDatabase(openVesperExecutor(name: name));

QueryExecutor openVesperExecutor({String name = 'vesper_vault'}) => driftDatabase(
  name: name,
  web: DriftWebOptions(
    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
    driftWorker: Uri.parse('drift_worker.js'),
    onResult: (result) {
      storageBackend.value = backendForWasm(result.chosenImplementation);
      if (result.missingFeatures.isNotEmpty) {
        debugPrint(
          'vesper storage: ${result.chosenImplementation.name}, '
          'missing ${result.missingFeatures.map((f) => f.name).join(', ')}',
        );
      }
    },
  ),
);
