// Spike (spec 01 task 1.6): does Drift's sqlite3 WASM build support FTS5 in the
// browser, and which storage backend does each browser get?
//
// Build:  flutter build web --wasm -t spikes/fts5_spike.dart -o build/spike
// Run:    dart spikes/run_spike.dart   (serves the build and drives Chrome, Edge, Firefox)
// The result is written to the document title (`FTS5_OK ...` / `FTS5_FAIL ...`),
// printed to the console, and reported to the runner over HTTP.
import 'dart:js_interop';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Table;
import 'package:web/web.dart' as web;

class SpikeDatabase extends GeneratedDatabase {
  SpikeDatabase(super.executor);

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  int get schemaVersion => 1;
}

Future<String> runSpike() async {
  String storage = 'native';
  final db = SpikeDatabase(
    driftDatabase(
      name: 'fts5_spike',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
        onResult: (WasmDatabaseResult result) {
          storage =
              '${result.chosenImplementation.name}'
              ' missing=${result.missingFeatures.map((f) => f.name).join('+')}';
        },
      ),
    ),
  );
  try {
    final version = await db.customSelect('SELECT sqlite_version() AS v').getSingle();
    await db.customStatement('CREATE VIRTUAL TABLE IF NOT EXISTS docs USING fts5(body)');
    await db.customStatement('DELETE FROM docs');
    await db.customStatement(
      "INSERT INTO docs(body) VALUES ('That dark purple pricing page'), ('Gym notes while raining')",
    );
    final hits = await db
        .customSelect(
          "SELECT rowid, bm25(docs) AS score, snippet(docs, 0, '[', ']', '...', 4) AS snip "
          "FROM docs WHERE docs MATCH 'purp*' ORDER BY score",
        )
        .get();
    final ok = hits.length == 1 && hits.single.read<String>('snip').contains('[purple]');
    return '${ok ? 'FTS5_OK' : 'FTS5_FAIL'} sqlite=${version.read<String>('v')} '
        'hits=${hits.length} storage=$storage';
  } on Object catch (e) {
    return 'FTS5_FAIL error=$e storage=$storage';
  } finally {
    await db.close();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final result = await runSpike();
  debugPrint(result);
  // Report back to the spike runner (spikes/run_spike.dart), which serves this build.
  try {
    await web.window.fetch('report?r=${Uri.encodeQueryComponent(result)}'.toJS).toDart;
  } on Object catch (e) {
    debugPrint('report failed: $e');
  }
  await SystemChrome.setApplicationSwitcherDescription(
    ApplicationSwitcherDescription(label: result, primaryColor: 0xFF0A0B0E),
  );
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: Text(result)),
    ),
  );
}
