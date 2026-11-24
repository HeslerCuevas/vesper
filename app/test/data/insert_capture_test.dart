import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  late VesperDatabase db;
  late MediaStore media;
  late CardRepository repo;

  // Tuesday 2026-11-24 16:10 at UTC-04:00.
  final now = DateTime.utc(2026, 11, 24, 20, 10);
  const offset = Duration(hours: -4);

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    media = MediaStore(db);
    repo = CardRepository(db, media);
  });
  tearDown(() => db.close());

  Future<MemoryCard> capture(CaptureDraft draft, {String? id}) =>
      repo.insertCapture(draft, now: now, utcOffset: offset, id: id);

  Future<CaptureAttachment> attach(
    String name,
    String mime,
    Modality kind, {
    double? duration,
    int fill = 1,
  }) async => CaptureAttachment(
    media: await media.put(Uint8List.fromList(List.filled(32, fill)), mime: mime),
    fileName: name,
    kind: kind,
    durationSec: duration,
  );

  test('a text capture is a divining card with Scribe fields and one outbox job', () async {
    final card = await capture(
      const CaptureDraft(text: 'Remember to call Maya tomorrow at 8pm. Notes at example.com/x'),
      id: 'c1',
    );

    expect(card.digestion.status, DigestionStatus.divining);
    expect(card.digestion.mode, DigestionMode.remote);
    expect(card.rawInputs.single.kind, Modality.text);
    expect(card.modalities, [Modality.text]);
    expect(card.headline, 'Remember to call Maya tomorrow at 8pm');
    expect(card.topicTags, isNotEmpty);
    expect(card.expiresAt, isNull);
    expect(card.contextStamp.dayOfWeek, DayOfWeek.tue);
    expect(card.contextStamp.timeOfDay, '16:10');
    expect(card.contextStamp.locationName, isNull);

    final stored = await repo.get('c1');
    expect(stored, card);

    final actions = await db.select(db.actionItems).get();
    expect(actions.single.title, 'Call Maya tomorrow at 8pm');
    expect(actions.single.origin, 'scribe');
    expect(actions.single.status, 'open');
    expect(actions.single.sourceCardId, 'c1');

    final jobs = await db.select(db.outboxJobs).get();
    expect(jobs.single.cardId, 'c1');
    expect(jobs.single.state, 'queued');
    expect(jobs.single.attempt, 0);
    expect(jobs.single.nextAt, now);
    expect(jobs.single.steps, ['archivist', 'chronomancer', 'oracle', 'embed']);
  });

  test('an explicit expiry is proposed from the text, never otherwise', () async {
    final expiring = await capture(
      const CaptureDraft(text: 'Wifi password for 24 hours: moonlit-42'),
      id: 'e1',
    );
    expect(expiring.expiresAt, DateTime.utc(2026, 11, 25, 20, 10));

    final plain = await capture(const CaptureDraft(text: 'Dinner with Maya on Friday'), id: 'p1');
    expect(plain.expiresAt, isNull);
  });

  test('text and attachments become ONE card with ordered raw inputs', () async {
    final image = await attach('shot.png', 'image/png', Modality.image, fill: 1);
    final voice = await attach(
      'voice.webm',
      'audio/webm;codecs=opus',
      Modality.audio,
      duration: 12.5,
      fill: 2,
    );
    final card = await capture(
      CaptureDraft(text: 'The venue we liked', attachments: [image, voice]),
      id: 'combo',
    );

    expect(card.rawInputs.map((r) => r.kind), [Modality.text, Modality.image, Modality.audio]);
    expect(card.rawInputs.map((r) => r.order), [0, 1, 2]);
    expect(card.modalities, [Modality.text, Modality.image, Modality.audio]);
    expect(card.rawInputs[2].mime, 'audio/webm', reason: 'codecs parameter is stripped');
    expect(card.rawInputs[2].durationSec, 12.5);
    expect(card.rawInputs[1].mediaId, image.media.id);
    expect(await db.select(db.cards).get(), hasLength(1));

    final job = await db.select(db.outboxJobs).getSingle();
    expect(job.steps, ['archivist', 'seer', 'medium', 'chronomancer', 'oracle', 'embed']);
  });

  test('an image or voice note alone needs no text', () async {
    final voice = await attach('v.m4a', 'audio/mp4', Modality.audio, duration: 3, fill: 3);
    final card = await capture(CaptureDraft(attachments: [voice]), id: 'v1');
    expect(card.rawInputs.single.kind, Modality.audio);
    expect(card.headline, isNull);
    expect(card.topicTags, isEmpty);
  });

  test('text that is only links becomes url inputs', () async {
    final card = await capture(
      const CaptureDraft(text: 'https://example.com/a  example.org/b'),
      id: 'u1',
    );
    expect(card.rawInputs.map((r) => r.kind), [Modality.url, Modality.url]);
    expect(card.rawInputs.map((r) => r.sourceUrl), [
      'https://example.com/a',
      'https://example.org/b',
    ]);

    final mixed = await capture(const CaptureDraft(text: 'Read example.com/a later'), id: 'u2');
    expect(mixed.rawInputs.single.kind, Modality.text);
  });

  test('an empty capture is refused and writes nothing', () async {
    await expectLater(capture(const CaptureDraft(text: '   ')), throwsArgumentError);
    expect(await db.select(db.cards).get(), isEmpty);
    expect(await db.select(db.outboxJobs).get(), isEmpty);
  });

  test('the card, its raw inputs and its job commit together or not at all', () async {
    final attachment = await attach('a.png', 'image/png', Modality.image);
    // Force the second insert to fail: a job with the same id already exists.
    await capture(const CaptureDraft(text: 'first'), id: 'dup');
    await expectLater(
      capture(
        CaptureDraft(text: 'second', attachments: [attachment]),
        id: 'dup',
      ),
      throwsA(isA<Object>()),
    );
    final cards = await db.select(db.cards).get();
    expect(cards, hasLength(1));
    expect((await repo.get('dup'))!.rawInputs.single.text, 'first');
  });

  test('the same inputs hash the same, different inputs differ', () async {
    final a = await capture(const CaptureDraft(text: 'same words'), id: 'h1');
    final b = await capture(const CaptureDraft(text: 'same words'), id: 'h2');
    final c = await capture(const CaptureDraft(text: 'other words'), id: 'h3');
    String hash(MemoryCard card) => CardRepository.contentHash(card.rawInputs);
    expect(hash(a), hash(b));
    expect(hash(a), isNot(hash(c)));
  });

  test('the capture time comes from the injectable clock', () async {
    final fixed = DateTime.utc(2026, 12, 25, 9);
    final card = await withClock(
      Clock.fixed(fixed),
      () => repo.insertCapture(const CaptureDraft(text: 'Merry things'), id: 'k1'),
    );
    expect(card.createdAt, fixed);
  });
}
