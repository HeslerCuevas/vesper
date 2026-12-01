import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/dossiers/dossier_service.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/notifications/notification_repository.dart';
import 'package:vesper/data/vault/vault_exporter.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/test_images.dart';

/// Spec 06 task 3.2, Requirement 5.1: the vault leaves as one zip with a `VaultSnapshot` JSON
/// and every original, byte for byte.
void main() {
  final t0 = DateTime.utc(2026, 11, 1, 12);

  late VesperDatabase db;
  late MediaStore media;
  late CardRepository cards;
  late VaultExporter exporter;

  setUp(() async {
    db = memoryDatabase();
    media = MediaStore(db);
    cards = CardRepository(db, media);
    exporter = VaultExporter(
      database: db,
      cards: cards,
      media: media,
      dossiers: DossierService(db),
      notifications: NotificationRepository(db),
      loadItems: () async => const [],
    );
  });

  tearDown(() => db.close());

  Future<MediaRef> seed() async {
    final png = await media.put(tinyPng, mime: 'image/png', width: 1, height: 1);
    final withPicture =
        makeCard(
          'pic',
          createdAt: t0,
          headline: 'A picture',
          text: 'Caption of the picture.',
        ).copyWith(
          rawInputs: [
            const RawInput(
              id: 'pic_text',
              kind: Modality.text,
              order: 0,
              text: 'Caption of the picture.',
            ),
            RawInput(
              id: 'pic_img',
              kind: Modality.image,
              order: 1,
              mediaId: png.id,
              mime: 'image/png',
              fileName: 'tiny.png',
            ),
          ],
          modalities: const [Modality.text, Modality.image],
        );
    await cards.upsert(withPicture);
    await cards.upsert(
      makeCard('other', createdAt: t0.add(const Duration(days: 1)), text: 'Plain.'),
    );
    await db
        .into(db.threads)
        .insert(
          ThreadsCompanion.insert(
            id: 'thread_semantic_link_other_pic',
            aId: 'other',
            bId: 'pic',
            sourceCardId: 'pic',
            type: 'semantic_link',
            explanation: const Value('Related.'),
            confidence: 0.8,
            createdAt: t0,
          ),
        );
    return png;
  }

  test('the archive holds vault.json, a README and every original, byte for byte', () async {
    final png = await seed();

    final export = await exporter.build(now: DateTime.utc(2026, 12, 2, 12));
    final zip = ZipDecoder().decodeBytes(export.bytes);

    expect(zip.files.map((f) => f.name).toSet(), {
      'vault.json',
      'README.txt',
      'media/${png.id}.png',
    });
    expect(export.cards, 2);
    expect(export.media, 1);
    expect(export.fileName, 'Vesper vault 2026-12-02.zip');

    final original = zip.findFile('media/${png.id}.png')!;
    expect(original.content, tinyPng, reason: 'originals are never re-encoded (GR-04)');
    expect(zip.findFile('README.txt')!.content, isNotEmpty);
  });

  test('vault.json is a VaultSnapshot that reads back whole', () async {
    final png = await seed();
    final at = DateTime.utc(2026, 12, 2, 12);
    final export = await exporter.build(now: at);
    final zip = ZipDecoder().decodeBytes(export.bytes);

    final json =
        jsonDecode(utf8.decode(zip.findFile('vault.json')!.content)) as Map<String, dynamic>;
    final snapshot = VaultSnapshot.fromJson(json);

    expect(snapshot.schemaVersion, VaultSnapshot.currentSchemaVersion);
    expect(snapshot.generatedAt, at);
    expect(snapshot.cards.map((c) => c.id).toSet(), {'pic', 'other'});
    expect(snapshot, await exporter.snapshot(now: at));

    final thread = snapshot.threads.single;
    expect(thread.sourceCardId, 'pic');
    expect(thread.targetCardId, 'other');
    expect(thread.relationshipType, RelationshipType.semanticLink);

    final entry = snapshot.media.single;
    expect(entry.id, png.id);
    expect(entry.path, 'media/${png.id}.png');
    expect(entry.sha256, png.sha256);
    expect(entry.mime, 'image/png');
    expect(entry.width, 1);

    final raw = snapshot.cards.firstWhere((c) => c.id == 'pic').rawInputs;
    expect(raw.last.mediaId, png.id, reason: 'the snapshot links the card to its original');
    expect(
      VaultInvariants.check(snapshot),
      isEmpty,
      reason: 'the export obeys every vault invariant',
    );
  });

  test('an empty vault exports an empty, valid snapshot', () async {
    final export = await exporter.build(now: DateTime.utc(2026, 12, 2, 12));
    final zip = ZipDecoder().decodeBytes(export.bytes);
    final snapshot = VaultSnapshot.fromJson(
      jsonDecode(utf8.decode(zip.findFile('vault.json')!.content)) as Map<String, dynamic>,
    );
    expect(snapshot.cards, isEmpty);
    expect(export.media, 0);
  });

  test('the file name carries the local date', () {
    expect(VaultExporter.fileNameFor(DateTime(2026, 1, 5, 12)), 'Vesper vault 2026-01-05.zip');
  });

  test('exporting reads the vault and writes nothing to it', () async {
    await seed();
    final before = await cards.count();
    await exporter.build();
    expect(await cards.count(), before);
    expect((await db.select(db.media).get()).length, 1);
  });
}
