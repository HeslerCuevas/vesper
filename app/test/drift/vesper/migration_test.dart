// Migration safety net (spec 01 task 4.5, Requirement 3.6).
//
// Every schema version is snapshotted in drift_schemas/vesper/ by
// `dart run drift_dev make-migrations`. When the schema changes:
//   1. bump VesperDatabase.currentSchemaVersion and add an `if (from < n)` step,
//   2. run `dart run drift_dev make-migrations` (adds drift_schema_vN.json and
//      regenerates test/drift/vesper/generated/),
//   3. extend this test with a vN-1 -> vN data check.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/db/vesper_database.dart';

import 'generated/schema.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('every snapshotted version migrates to the current schema', () async {
    for (final from in GeneratedHelper.versions) {
      final connection = await verifier.startAt(from);
      final db = VesperDatabase(connection);
      await verifier.migrateAndValidate(db, VesperDatabase.currentSchemaVersion);
      await db.close();
    }
  });

  test('the newest snapshot is the current schema version', () {
    expect(GeneratedHelper.versions.last, VesperDatabase.currentSchemaVersion);
  });

  test('a v1 database file reopens with its data intact', () async {
    final dir = Directory('build/test-tmp/migration-${DateTime.now().microsecondsSinceEpoch}')
      ..createSync(recursive: true);
    final file = File('${dir.path}/vault.sqlite');
    final t = DateTime.utc(2026, 11, 23, 12);
    try {
      final first = VesperDatabase(NativeDatabase(file));
      await first
          .into(first.cards)
          .insert(
            CardsCompanion.insert(
              id: 'kept',
              createdAt: t,
              lastInteractedAt: t,
              digestionStatus: 'indexed',
              digestionMode: 'local',
              modalities: const ['text'],
              contextStamp: const {'dayOfWeek': 'mon', 'timeOfDay': '12:00'},
              derived: const {'topicTags': <String>[]},
            ),
          );
      await first.close();

      final reopened = VesperDatabase(NativeDatabase(file));
      final version = await reopened.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), VesperDatabase.currentSchemaVersion);
      final row = await reopened.select(reopened.cards).getSingle();
      expect(row.id, 'kept');
      expect(row.createdAt, t);
      expect(row.expiresAt, isNull);
      await reopened.close();
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}
