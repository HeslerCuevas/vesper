import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_files_io.dart';
import 'package:vesper/data/media/media_store.dart';

Uint8List _randomBytes(int n, int seed) {
  final r = Random(seed);
  return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
}

void main() {
  late VesperDatabase db;
  late Directory tmp;

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    tmp = Directory('build/test-tmp/media-${DateTime.now().microsecondsSinceEpoch}')
      ..createSync(recursive: true);
  });
  tearDown(() async {
    await db.close();
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  final cases = <String, MediaStore Function()>{
    'blob (web)': () => MediaStore(db),
    'files (mobile)': () => MediaStore(db, files: IoMediaFileBackend(tmp)),
  };

  for (final MapEntry(key: name, value: make) in cases.entries) {
    group(name, () {
      test('reads back byte-for-byte, including empty and 3 MB payloads', () async {
        final store = make();
        for (final (i, size) in [0, 1, 4096, 3 * 1024 * 1024].indexed) {
          final bytes = _randomBytes(size, i);
          final ref = await store.put(bytes, mime: 'image/png');
          expect(ref.byteLength, size);
          expect(await store.read(ref.id), orderedEquals(bytes));
        }
      });

      test('identical bytes are stored once', () async {
        final store = make();
        final bytes = _randomBytes(1000, 7);
        final a = await store.put(bytes, mime: 'image/png');
        final b = await store.put(Uint8List.fromList(bytes), mime: 'image/png');
        expect(a.id, b.id);
        expect(await db.select(db.media).get(), hasLength(1));
      });

      test('orphan cleanup keeps referenced media', () async {
        final store = make();
        final kept = await store.put(_randomBytes(10, 1), mime: 'audio/mp4');
        final orphan = await store.put(_randomBytes(10, 2), mime: 'image/png');
        final t = DateTime.utc(2026, 11, 23);
        await db
            .into(db.cards)
            .insert(
              CardsCompanion.insert(
                id: 'c',
                createdAt: t,
                lastInteractedAt: t,
                digestionStatus: 'indexed',
                digestionMode: 'local',
                modalities: const ['audio'],
                contextStamp: const {},
                derived: const {},
              ),
            );
        await db
            .into(db.rawInputs)
            .insert(
              RawInputsCompanion.insert(
                id: 'r',
                cardId: 'c',
                kind: 'audio',
                ord: 0,
                mediaId: Value(kept.id),
              ),
            );
        expect(await store.deleteOrphans(), 1);
        expect(await store.describe(kept.id), isNotNull);
        expect(await store.describe(orphan.id), isNull);
        await expectLater(store.read(orphan.id), throwsA(isA<MediaNotFoundError>()));
      });
    });
  }
}
