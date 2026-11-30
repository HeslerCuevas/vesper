// Migration safety net (spec 01 task 4.5, Requirement 3.6; v3 added by spec 03 task 3.1).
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

  test('v1 to v2 keeps existing cards and adds a working outbox', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute(
      'INSERT INTO cards (id, created_at, last_interacted_at, digestion_status, '
      "digestion_mode, modalities, context_stamp, derived) VALUES ('old', 1, 1, 'indexed', "
      "'local', '[\"text\"]', '{}', '{}')",
    );
    final db = VesperDatabase(schema.newConnection());
    // The database class migrates in one go to the current version.
    await verifier.migrateAndValidate(db, VesperDatabase.currentSchemaVersion);

    expect((await db.select(db.cards).getSingle()).id, 'old');
    await db
        .into(db.outboxJobs)
        .insert(
          OutboxJobsCompanion.insert(
            id: 'job_1',
            cardId: 'old',
            contentHash: 'abc',
            steps: const ['archivist', 'seer'],
            nextAt: DateTime.utc(2026, 11, 24),
            createdAt: DateTime.utc(2026, 11, 24),
          ),
        );
    final job = await db.select(db.outboxJobs).getSingle();
    expect(job.state, 'queued');
    expect(job.attempt, 0);

    // `(cardId, contentHash)` is the idempotency key: a second job for it is refused.
    await expectLater(
      db
          .into(db.outboxJobs)
          .insert(
            OutboxJobsCompanion.insert(
              id: 'job_2',
              cardId: 'old',
              contentHash: 'abc',
              steps: const ['archivist'],
              nextAt: DateTime.utc(2026, 11, 24),
              createdAt: DateTime.utc(2026, 11, 24),
            ),
          ),
      throwsA(isA<Exception>()),
    );

    // Deleting the card removes its job.
    await db.customStatement("DELETE FROM cards WHERE id = 'old'");
    expect(await db.select(db.outboxJobs).get(), isEmpty);
    await db.close();
  });

  test('v2 to v3 keeps existing media and adds an empty peaks column that takes a blob', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase.execute(
      'INSERT INTO media (id, mime, sha256, byte_length, bytes, duration_sec, created_at) '
      "VALUES ('m_old', 'audio/webm', 'abc', 3, x'010203', 12.5, 1)",
    );
    final db = VesperDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);

    final old = await db.select(db.media).getSingle();
    expect(old.id, 'm_old');
    expect(old.durationSec, 12.5);
    expect(old.bytes, [1, 2, 3], reason: 'the original bytes are untouched (GR-04)');
    expect(old.peaks, isNull, reason: 'peaks are computed the first time they are needed');

    await (db.update(db.media)..where((m) => m.id.equals('m_old'))).write(
      MediaCompanion(peaks: Value(Uint8List.fromList([0, 128, 255]))),
    );
    expect((await db.select(db.media).getSingle()).peaks, [0, 128, 255]);
    await db.close();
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
