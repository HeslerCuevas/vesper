import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/expiry/expiry_sweeper.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/seed/seed_importer.dart';
import 'package:vesper/data/settings/settings_repository.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/card_factory.dart';

const _seedDir = 'assets/seed';

String _seedJson() => File('$_seedDir/guest_vault.json').readAsStringSync();

class _Harness {
  _Harness({SeedJsonLoader? json, SeedMediaLoader? media}) {
    db = VesperDatabase(NativeDatabase.memory());
    cards = CardRepository(db, MediaStore(db));
    settings = SettingsRepository(db);
    importer = SeedImporter(
      db: db,
      cards: cards,
      media: MediaStore(db),
      settings: settings,
      loadJson: json ?? () async => _seedJson(),
      loadMedia: media ?? (path) async => File('$_seedDir/$path').readAsBytesSync(),
    );
  }

  late final VesperDatabase db;
  late final CardRepository cards;
  late final SettingsRepository settings;
  late final SeedImporter importer;

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle()).read<int>('n');
}

void main() {
  late _Harness h;
  tearDown(() async => h.db.close());

  final noon = DateTime.utc(2031, 6, 15, 16);

  group('first run', () {
    test('imports the whole Guest Vault into an empty database', () async {
      h = _Harness();
      final result = await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      expect(result.outcome, SeedOutcome.imported);
      expect(result.cards, greaterThanOrEqualTo(24));
      expect(await h.cards.count(), result.cards);
      expect(await h.count('threads'), 6);
      expect(await h.count('action_items'), 9);
      expect(await h.count('micro_steps'), 4);
      expect(await h.count('dossiers'), 3);
      expect(await h.count('dossier_mentions'), 11);
      expect(await h.count('notifications'), 3);
      expect(await h.count('embeddings'), result.cards);
      // The Brain Dump children share the master's audio, which is stored once.
      expect(await h.count('media'), 11);
      expect(await h.settings.get(SettingKeys.seedVersion), '4');
    });

    test('stores the original media bytes unmodified (GR-04)', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      final walk = await h.cards.get('card_walk');
      final stored = await MediaStore(h.db).read(walk!.rawInputs.first.mediaId!);
      expect(stored, File('$_seedDir/media/walk-home.wav').readAsBytesSync());
    });

    test('is searchable right away: the full-text index has every card', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      final hits = await h.db
          .customSelect("SELECT card_id FROM cards_fts WHERE cards_fts MATCH 'lentil OR tomatoes'")
          .get();
      expect(hits, isNotEmpty);
    });
  });

  group('rebasing', () {
    for (final now in [
      DateTime.utc(2027, 1, 2, 3, 4),
      DateTime.utc(2031, 6, 15, 16),
      DateTime.utc(2040, 12, 31, 23, 59),
    ]) {
      test('keeps every relative age on $now', () async {
        h = _Harness();
        await withClock(Clock.fixed(now), h.importer.importIfEmpty);
        Future<MemoryCard> card(String id) async => (await h.cards.get(id))!;

        expect(now.difference((await card('card_rain')).createdAt), const Duration(minutes: 25));
        expect(
          now.difference((await card('card_cup')).createdAt),
          const Duration(days: 3, hours: 9),
        );
        expect(
          now.difference((await card('card_coffee_old')).createdAt),
          const Duration(days: 21, hours: 3),
        );
        expect(
          now.difference((await card('card_harbor')).createdAt),
          const Duration(days: 182, hours: 6),
        );
        // The note that fades on its own has 8 minutes left, on any date.
        expect((await card('card_parking')).expiresAt!.difference(now), const Duration(minutes: 8));
        // Nothing else can ever be deleted.
        final others = (await h.cards.watchAll().first).where((c) => c.id != 'card_parking');
        expect(others.every((c) => c.expiresAt == null), isTrue);
      });
    }

    test('deadlines stay in the future and the goal keeps its steps', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      final due = await h.db
          .customSelect(
            "SELECT due_date FROM action_items WHERE status = 'open' AND due_date IS NOT NULL",
          )
          .get();
      expect(due.length, greaterThanOrEqualTo(5));
      final nowMicros = noon.microsecondsSinceEpoch;
      for (final row in due) {
        expect(row.read<int>('due_date'), greaterThan(nowMicros));
      }
      // The goal's steps arrive unplaced: the Micro-Step Splitter puts them on the calendar.
      final steps = await h.db.customSelect('SELECT slot_start FROM micro_steps').get();
      expect(steps, hasLength(4));
      expect(steps.every((row) => row.read<int?>('slot_start') == null), isTrue);
    });

    test('the concert flyer\'s task is placed two days off at 8 PM local, on any day', () async {
      for (final importedAt in [
        DateTime(2031, 6, 15, 16),
        DateTime(2031, 12, 30, 23, 30),
        DateTime(2032, 2, 27, 6),
      ]) {
        h = _Harness();
        await withClock(Clock.fixed(importedAt), h.importer.importIfEmpty);
        final row = await h.db
            .customSelect(
              "SELECT due_date, due_granularity, source_card_id FROM action_items WHERE id = 'task_concert'",
            )
            .getSingle();
        final due = DateTime.fromMicrosecondsSinceEpoch(
          row.read<int>('due_date'),
          isUtc: true,
        ).toLocal();
        expect(due, DateTime(importedAt.year, importedAt.month, importedAt.day + 2, 20));
        expect(row.read<String>('due_granularity'), 'time');
        expect(row.read<String>('source_card_id'), 'card_concert');
        await h.db.close();
      }
    });
  });

  group('the expiring note (spec 03 task 8.1)', () {
    test('has exactly 8 minutes left at the moment of import, not only after the rebase', () async {
      h = _Harness();
      final importedAt = DateTime.utc(2031, 6, 15, 16, 0, 7, 123);
      await withClock(Clock.fixed(importedAt), h.importer.importIfEmpty);
      final parking = (await h.cards.get(SeedImporter.expiringNoteId))!;
      expect(parking.expiresAt, importedAt.add(SeedImporter.expiringNoteLifetime));
      expect(SeedImporter.expiringNoteLifetime, const Duration(minutes: 8));
    });

    test('is the only seed memory that can ever dissolve', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      final all = await h.cards.watchAll().first;
      expect(all.where((c) => c.expiresAt != null).map((c) => c.id), [SeedImporter.expiringNoteId]);
    });

    test('the sweeper dissolves it 8 minutes after first load, and nothing else', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      final before = await h.cards.count();
      var now = noon;
      final sweeper = ExpirySweeper(repository: h.cards, now: () => now);
      expect(await sweeper.start(), 0);
      expect(sweeper.nextWake!.difference(noon), const Duration(minutes: 8, milliseconds: 2));

      now = noon.add(const Duration(minutes: 7, seconds: 59));
      expect(await sweeper.sweep(), 0, reason: 'a second early');
      now = noon.add(const Duration(minutes: 8));
      expect(await sweeper.sweep(), 1);
      expect(await h.cards.get(SeedImporter.expiringNoteId), isNull);
      expect(await h.cards.count(), before - 1);
      sweeper.dispose();
    });

    test('Reset Guest Vault brings it back with a fresh 8 minutes', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      await h.cards.deleteExpiredCard(
        SeedImporter.expiringNoteId,
        noon.add(const Duration(minutes: 9)),
      );
      final later = noon.add(const Duration(hours: 3));
      await withClock(Clock.fixed(later), h.importer.restore);
      final parking = (await h.cards.get(SeedImporter.expiringNoteId))!;
      expect(parking.expiresAt, later.add(const Duration(minutes: 8)));
    });
  });

  group('idempotence', () {
    test('a second import is a no-op', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      final before = await h.cards.watchAll().first;

      final again = await withClock(
        Clock.fixed(noon.add(const Duration(days: 9))),
        h.importer.importIfEmpty,
      );
      expect(again.outcome, SeedOutcome.skipped);
      final after = await h.cards.watchAll().first;
      expect(after.map((c) => c.toJson()), before.map((c) => c.toJson()));
      expect(await h.count('media'), 11);
    });

    test('a vault with the user\'s own cards is never mixed with sample data', () async {
      h = _Harness();
      await h.cards.upsert(
        makeCard('mine', createdAt: noon, headline: 'My own thought', text: 'Mine.'),
      );
      final result = await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      expect(result.outcome, SeedOutcome.skipped);
      expect(await h.cards.count(), 1);
      expect(await h.settings.get(SettingKeys.seedVersion), isNull);
    });
  });

  group('resilience', () {
    test('corrupt JSON fails quietly and leaves an empty, working vault', () async {
      h = _Harness(json: () async => '{ this is not json');
      final result = await h.importer.importIfEmpty();
      expect(result.outcome, SeedOutcome.failed);
      expect(await h.cards.count(), 0);
      expect(await h.settings.get(SettingKeys.seedVersion), isNull);
      // The app can still capture into the empty vault.
      await h.cards.upsert(makeCard('mine', createdAt: noon, text: 'Still works.'));
      expect(await h.cards.count(), 1);
    });

    test('JSON of the wrong shape fails quietly', () async {
      h = _Harness(json: () async => '[1, 2, 3]');
      expect((await h.importer.importIfEmpty()).outcome, SeedOutcome.failed);
      await h.db.close();
      h = _Harness(json: () async => '{"schemaVersion": 1}');
      expect((await h.importer.importIfEmpty()).outcome, SeedOutcome.failed);
    });

    test('a half-valid seed is rolled back completely', () async {
      final broken = jsonDecode(_seedJson()) as Map<String, dynamic>;
      // A thread that points at a card that does not exist breaks the last card write.
      (broken['threads'] as List).add({
        'id': 'thread_ghost',
        'sourceCardId': 'card_rain',
        'targetCardId': 'card_does_not_exist',
        'relationshipType': 'semantic_link',
        'explanation': '',
        'confidenceScore': 0.5,
        'createdAt': '2026-11-23T22:00:00Z',
      });
      h = _Harness(json: () async => jsonEncode(broken));
      final result = await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      expect(result.outcome, SeedOutcome.failed);
      expect(await h.cards.count(), 0, reason: 'cards written before the failure are rolled back');
      expect(await h.count('threads'), 0);
      expect(await h.settings.get(SettingKeys.seedVersion), isNull);
      expect(await h.count('media'), 0, reason: 'orphaned media is cleaned up');
    });

    test('a missing media file fails quietly', () async {
      h = _Harness(media: (path) async => throw const FileSystemException('missing'));
      expect((await h.importer.importIfEmpty()).outcome, SeedOutcome.failed);
      expect(await h.cards.count(), 0);
    });

    test('a failed import can be retried after the cause is fixed', () async {
      var broken = true;
      h = _Harness(json: () async => broken ? 'nope' : _seedJson());
      expect((await h.importer.importIfEmpty()).outcome, SeedOutcome.failed);
      broken = false;
      expect(
        (await withClock(Clock.fixed(noon), h.importer.importIfEmpty)).outcome,
        SeedOutcome.imported,
      );
    });
  });

  group('Reset Guest Vault', () {
    test('restores the sample memories and never touches the user\'s own', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      await h.cards.upsert(makeCard('mine', createdAt: noon, headline: 'Mine', text: 'My own.'));

      // The user changes a sample card: pins it and edits the title.
      final cup = (await h.cards.get('card_cup'))!;
      await h.cards.upsert(
        cup.copyWith(
          isPinned: true,
          headline: 'My cup',
          userEdited: const UserEdited(headline: true),
        ),
      );

      final later = noon.add(const Duration(days: 12));
      final result = await withClock(Clock.fixed(later), h.importer.restore);
      expect(result.outcome, SeedOutcome.imported);

      final restored = (await h.cards.get('card_cup'))!;
      expect(restored.isPinned, isFalse);
      // Back to what the crew wrote for the seed, not the title the user typed.
      final seeded = (jsonDecode(_seedJson()) as Map<String, dynamic>)['cards'] as List<dynamic>;
      final seedCup = seeded.cast<Map<String, dynamic>>().firstWhere((c) => c['id'] == 'card_cup');
      expect(restored.headline, seedCup['headline']);
      expect(restored.headline, isNot('My cup'));
      // Fresh ages from the moment of the reset.
      expect(later.difference(restored.createdAt), const Duration(days: 3, hours: 9));
      // The user's own memory is exactly as it was.
      expect((await h.cards.get('mine'))!.headline, 'Mine');
      expect(await h.cards.count(), result.cards + 1);
      expect(await h.count('media'), 11, reason: 'media is not duplicated');
      expect(await h.count('threads'), 6);
    });

    test('brings back the note that faded away', () async {
      h = _Harness();
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      // Ten minutes pass, and the one expiring note dissolves through the guarded path.
      await h.cards.deleteExpiredCard('card_parking', noon.add(const Duration(minutes: 10)));
      expect(await h.cards.get('card_parking'), isNull);

      await withClock(Clock.fixed(noon.add(const Duration(hours: 1))), h.importer.restore);
      expect(await h.cards.get('card_parking'), isNotNull);
    });

    test('a failed reset changes nothing', () async {
      var broken = false;
      h = _Harness(json: () async => broken ? 'nope' : _seedJson());
      await withClock(Clock.fixed(noon), h.importer.importIfEmpty);
      final before = (await h.cards.watchAll().first).map((c) => c.toJson()).toList();
      broken = true;
      expect((await h.importer.restore()).outcome, SeedOutcome.failed);
      expect((await h.cards.watchAll().first).map((c) => c.toJson()), before);
    });
  });

  test('the bundled assets are consistent with each other', () {
    final raw = jsonDecode(_seedJson()) as Map<String, dynamic>;
    final paths = [
      for (final m in raw['media'] as List) (m as Map<String, dynamic>)['path']! as String,
    ];
    expect(paths, isNotEmpty);
    for (final p in paths) {
      expect(File('$_seedDir/$p').existsSync(), isTrue, reason: p);
    }
  });
}
