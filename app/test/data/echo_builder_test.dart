import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/notifications/echo_builder.dart';
import 'package:vesper/data/notifications/notification_repository.dart';
import 'package:vesper/data/settings/settings_repository.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 05 task 5.1: the Memory Echo builder. At most one digest every 3 days, three or more
/// unopened memories on one topic from the last 7 days, kept in the app, and a forced run for
/// the demo that uses the same builder.
void main() {
  // Wednesday, Dec 2 2026, 9:00 AM local.
  final t0 = DateTime(2026, 12, 2, 9);

  late VesperDatabase db;
  late CardRepository cards;
  late NotificationRepository repo;
  late SettingsRepository settings;
  late EchoBuilder builder;

  setUp(() {
    db = memoryDatabase();
    cards = CardRepository(db, MediaStore(db));
    repo = NotificationRepository(db);
    settings = SettingsRepository(db);
    builder = EchoBuilder(
      repository: repo,
      settings: settings,
      database: db,
      loadCards: () => cards.watchAll().first,
    );
  });

  tearDown(() => db.close());

  MemoryCard saved(
    String id,
    int daysAgo, {
    List<String> tags = const ['ui design'],
    DateTime? opened,
  }) => makeCard(
    id,
    createdAt: t0.subtract(Duration(days: daysAgo)),
    lastInteractedAt: opened,
    headline: 'Link $id',
    text: 'https://example.com/$id',
  ).copyWith(topicTags: tags);

  test('three unopened memories on a topic make one digest, in the app only', () async {
    await storeAll(cards, [
      saved('a', 1),
      saved('b', 3),
      saved('c', 5),
      saved('x', 2, tags: ['food']),
    ]);
    final event = await builder.runIfDue(now: t0);
    expect(event, isNotNull);
    expect(event!.type, NotificationType.resurfaceDigest);
    expect(event.title, 'You saved 3 notes about ui design this week');
    expect(event.relatedCardIds, ['a', 'b', 'c'], reason: 'newest first');
    expect(event.sourceCardId, 'a');
    expect(event.scheduledFor, t0.toUtc());
    expect(event.dedupeKey, startsWith('resurface_digest:'));
    expect(await repo.all(), hasLength(1));
  });

  test('a second run within three days makes nothing, and one after three days does', () async {
    await storeAll(cards, [saved('a', 1), saved('b', 2), saved('c', 3)]);
    expect(await builder.runIfDue(now: t0), isNotNull);

    expect(await builder.runIfDue(now: t0.add(const Duration(hours: 1))), isNull);
    expect(await builder.runIfDue(now: t0.add(const Duration(days: 2, hours: 23))), isNull);
    expect(await repo.all(), hasLength(1));

    final later = t0.add(const Duration(days: 3));
    final again = await builder.runIfDue(now: later);
    expect(again, isNotNull, reason: 'three days have passed and the cards are still unopened');
    expect(await repo.all(), hasLength(2));
  });

  test('a run with no cluster stores nothing and does not start the three-day wait', () async {
    await storeAll(cards, [saved('a', 1), saved('b', 3)]);
    expect(await builder.runIfDue(now: t0), isNull);
    expect(await settings.get(SettingKeys.lastEchoRun), isNull);

    await storeAll(cards, [saved('c', 2)]);
    expect(await builder.runIfDue(now: t0), isNotNull, reason: 'the third card is enough');
  });

  test('opened, old and expiring memories do not count', () async {
    await storeAll(cards, [
      saved('a', 1),
      saved('b', 2),
      saved('opened', 2, opened: t0.subtract(const Duration(days: 1))),
      saved('old', 9),
      makeCard(
        'dying',
        createdAt: t0.subtract(const Duration(days: 1)),
        text: 'x',
        expiresAt: t0.add(const Duration(days: 2)),
      ).copyWith(topicTags: ['ui design']),
    ]);
    expect(await builder.runIfDue(now: t0), isNull);
  });

  test('a cluster joined by threads counts without a shared tag', () async {
    await storeAll(cards, [
      saved('a', 1, tags: ['one']),
      saved('b', 2, tags: ['two']),
      saved('c', 3, tags: ['three']),
    ]);
    Future<void> link(String x, String y) => db
        .into(db.threads)
        .insert(
          ThreadsCompanion.insert(
            id: 't_$x$y',
            aId: x,
            bId: y,
            sourceCardId: x,
            type: 'semantic_link',
            confidence: 0.8,
            createdAt: t0.toUtc(),
          ),
        );
    await link('a', 'b');
    await link('b', 'c');
    final event = await builder.runIfDue(now: t0);
    expect(event!.title, 'You saved 3 notes that belong together this week');
    expect(event.relatedCardIds!.toSet(), {'a', 'b', 'c'});
  });

  test('forceRun skips the wait and uses the same builder, again and again', () async {
    await storeAll(cards, [saved('a', 1), saved('b', 3), saved('c', 5)]);
    await builder.runIfDue(now: t0);
    final first = await builder.forceRun(now: t0);
    final second = await builder.forceRun(now: t0);
    expect(first, isNotNull);
    expect(second, isNotNull);
    expect(first!.id, isNot(second!.id));
    expect(first.type, NotificationType.resurfaceDigest);
    expect(await repo.all(), hasLength(3));
  });

  test('forceRun widens to the last 30 days, then to opened memories, then gives up', () async {
    await storeAll(cards, [saved('a', 12), saved('b', 15), saved('c', 20)]);
    final wide = await builder.forceRun(now: t0);
    expect(wide!.title, 'You saved 3 notes about ui design recently');

    await db.delete(db.cards).go();
    await storeAll(cards, [
      saved('a', 3, opened: t0),
      saved('b', 4, opened: t0),
      saved('c', 5, opened: t0),
    ]);
    expect(await builder.forceRun(now: t0), isNotNull, reason: 'opened ones count when forced');

    await db.delete(db.cards).go();
    await storeAll(cards, [saved('a', 3), saved('b', 4)]);
    expect(await builder.forceRun(now: t0), isNull);
  });

  test('the builder reads the clock when no time is given', () async {
    await storeAll(cards, [saved('a', 1), saved('b', 3), saved('c', 5)]);
    final event = await withClock(Clock.fixed(t0), builder.runIfDue);
    expect(event!.scheduledFor, t0.toUtc());
  });
}
