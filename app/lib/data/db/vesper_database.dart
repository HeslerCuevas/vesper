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
  ],
  include: {'search.drift'},
)
class VesperDatabase extends _$VesperDatabase {
  VesperDatabase(super.executor);

  /// Bump with a new step in [migration] whenever the schema changes (task 4.5).
  static const int currentSchemaVersion = 1;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 is the first schema. Future steps go here, one `if (from < n)` block each.
    },
    beforeOpen: (details) async {
      // Cascading deletes and the thread CHECK constraints depend on this.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
