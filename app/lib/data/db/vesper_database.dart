import 'dart:typed_data';

import 'package:drift/drift.dart';

import 'converters.dart';
import 'tables.dart';

part 'vesper_database.g.dart';

/// The local-first vault (spec 01 Requirement 3). One SQLite database on every
/// platform: native on Android/iOS, sqlite3 WASM in a worker on the web.
@DriftDatabase(
  tables: [
    Cards,
    RawInputs,
    Media,
    Embeddings,
    Threads,
    ActionItems,
    MicroSteps,
    Dossiers,
    DossierMentions,
    Notifications,
    Settings,
    OutboxJobs,
  ],
  include: {'search.drift'},
)
class VesperDatabase extends _$VesperDatabase {
  VesperDatabase(super.executor);

  /// Bump with a new step in [migration] whenever the schema changes (task 4.5).
  static const int currentSchemaVersion = 3;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v2: the digestion outbox (spec 02 task 3.1).
      if (from < 2) {
        await m.createTable(outboxJobs);
        await m.createIndex(outboxDue);
      }
      // v3: the EVP peak envelope of a recording (spec 03 task 3.1).
      if (from < 3) {
        await m.addColumn(media, media.peaks);
      }
    },
    beforeOpen: (details) async {
      // Cascading deletes and the thread CHECK constraints depend on this.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
