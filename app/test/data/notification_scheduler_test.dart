import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/actions/action_item_repository.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/notifications/notification_repository.dart';
import 'package:vesper/data/notifications/notification_scheduler.dart';
import 'package:vesper/data/notifications/system_notifier.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/fake_system_notifier.dart';

/// Spec 05 task 4.5: the scheduler with a fake clock. Recomputing is idempotent, a moved due
/// date moves its alerts, a finished task takes its unsent alerts away, an expiry plans its
/// warnings, a new time zone refreshes only the words, and the demo alert goes out at once.
void main() {
  // Wednesday, Dec 2 2026, 9:00 AM local.
  final t0 = DateTime(2026, 12, 2, 9);

  late VesperDatabase db;
  late NotificationRepository repo;
  late FakeSystemNotifier system;
  late NotificationScheduler scheduler;
  late CardRepository cards;
  late ActionItemRepository items;

  setUp(() async {
    db = memoryDatabase();
    repo = NotificationRepository(db);
    system = FakeSystemNotifier(current: SystemPermission.granted);
    cards = CardRepository(db, MediaStore(db));
    items = ActionItemRepository(db);
    scheduler = NotificationScheduler(
      repository: repo,
      system: system,
      loadItems: () => items.watchAll().first,
      loadCards: () => cards.watchAll().first,
    );
    await storeAll(cards, [
      makeCard(
        'flyer',
        createdAt: DateTime(2026, 11, 28, 18),
        headline: 'Concert flyer',
        text: 'x',
      ),
      makeCard('note', createdAt: DateTime(2026, 11, 29, 10), headline: 'Parking spot', text: 'y'),
    ]);
  });

  tearDown(() => db.close());

  Future<void> addItem(String id, DateTime due, {String granularity = 'time'}) => db
      .into(db.actionItems)
      .insert(
        ActionItemsCompanion.insert(
          id: id,
          sourceCardId: 'flyer',
          title: 'Go to the concert',
          status: 'open',
          origin: 'chronomancer',
          appliedCommandIds: const [],
          dueDate: Value(due.toUtc()),
          dueGranularity: Value(granularity),
          createdAt: DateTime(2026, 11, 28).toUtc(),
          updatedAt: DateTime(2026, 11, 28).toUtc(),
        ),
      );

  Future<List<NotificationEvent>> stored() => repo.all();

  Map<String, DateTime> byKey(List<NotificationEvent> events) => {
    for (final e in events) e.dedupeKey!: e.scheduledFor,
  };

  test('a deadline stores its 24 hour and 1 hour alerts in UTC, once', () async {
    await addItem('concert', DateTime(2026, 12, 4, 20));
    expect(await scheduler.recompute(now: t0), isTrue);
    final events = await stored();
    expect(byKey(events), {
      'deadline:concert:24h': DateTime(2026, 12, 3, 20).toUtc(),
      'deadline:concert:1h': DateTime(2026, 12, 4, 19).toUtc(),
    });
    expect(events.every((e) => e.scheduledFor.isUtc), isTrue);
    expect(events.first.read, isFalse);
    final day = events.firstWhere((e) => e.dedupeKey!.endsWith('24h'));
    expect(day.title, 'Go to the concert');
    expect(day.sourceCardId, 'flyer');
    expect(day.contextLine, 'Due tomorrow at 8:00 PM, from your note on Nov 28');
  });

  test('recomputing again, and again, stores the same rows and says nothing changed', () async {
    await addItem('concert', DateTime(2026, 12, 4, 20));
    await scheduler.recompute(now: t0);
    final first = await stored();
    for (var i = 0; i < 3; i++) {
      expect(await scheduler.recompute(now: t0), isFalse, reason: 'run ${i + 2}');
    }
    final again = await stored();
    expect([for (final e in again) e.id], [for (final e in first) e.id], reason: 'same ids');
    expect(again.length, 2);
  });

  test('two recomputes started together do not interleave or double the rows', () async {
    await addItem('concert', DateTime(2026, 12, 4, 20));
    await Future.wait([scheduler.recompute(now: t0), scheduler.recompute(now: t0)]);
    expect((await stored()).length, 2);
  });

  test('a moved due date moves the alerts and makes them unread again', () async {
    await addItem('concert', DateTime(2026, 12, 4, 20));
    await scheduler.recompute(now: t0);
    final key = (await stored()).firstWhere((e) => e.dedupeKey!.endsWith('24h'));
    await repo.markRead(key.id);

    await (db.update(db.actionItems)..where((a) => a.id.equals('concert'))).write(
      ActionItemsCompanion(dueDate: Value(DateTime(2026, 12, 6, 20).toUtc())),
    );
    expect(await scheduler.recompute(now: t0), isTrue);
    final moved = (await stored()).firstWhere((e) => e.dedupeKey == 'deadline:concert:24h');
    expect(moved.id, key.id, reason: 'the same alert, moved');
    expect(moved.scheduledFor, DateTime(2026, 12, 5, 20).toUtc());
    expect(moved.read, isFalse);
  });

  test('completing the task removes its unsent alerts and keeps the ones already sent', () async {
    await addItem('concert', DateTime(2026, 12, 3, 12));
    await scheduler.recompute(now: t0); // 24h at Dec 2 12:00, 1h at Dec 3 11:00: both ahead
    // Time passes: the 24 hour alert is sent. The task is then done.
    final later = DateTime(2026, 12, 2, 13);
    await items.apply(
      Complete(commandId: 'c1', itemId: 'concert'),
      now: later,
    );
    await scheduler.recompute(now: later);
    expect(byKey(await stored()).keys, ['deadline:concert:24h'], reason: 'the sent one stays');
  });

  test('an expiry plans warnings at 1 hour and 10 minutes, and clearing it removes them', () async {
    await cards.setExpiry('note', DateTime(2026, 12, 2, 12));
    await scheduler.recompute(now: t0);
    final events = await stored();
    expect(byKey(events), {
      'expiry_warning:note:1h': DateTime(2026, 12, 2, 11).toUtc(),
      'expiry_warning:note:10m': DateTime(2026, 12, 2, 11, 50).toUtc(),
    });
    expect(events.first.type, NotificationType.expiryWarning);
    expect(events.first.title, 'Parking spot');
    expect(events.first.contextLine, contains('from your note on Nov 29'));

    await cards.setExpiry('note', null);
    await scheduler.recompute(now: t0);
    expect(await stored(), isEmpty);
  });

  test('a time-zone change refreshes the words and keeps the instants and the read flag', () async {
    await addItem('concert', DateTime(2026, 12, 4, 20));
    await scheduler.recompute(now: t0);
    final before = (await stored()).firstWhere((e) => e.dedupeKey!.endsWith('24h'));
    await repo.markRead(before.id);

    // The same instant, planned with the words another zone would give.
    final replanned = PlannedNotification(
      dedupeKey: before.dedupeKey!,
      type: before.type,
      title: before.title,
      contextLine: 'Due tomorrow at 9:00 PM, from your note on Nov 28',
      sourceCardId: before.sourceCardId,
      scheduledFor: before.scheduledFor,
    );
    expect(await repo.reconcile([replanned], now: t0), isTrue);
    final after = (await stored()).firstWhere((e) => e.dedupeKey == before.dedupeKey);
    expect(after.scheduledFor, before.scheduledFor, reason: 'the instant is UTC and unchanged');
    expect(after.contextLine, contains('9:00 PM'));
    expect(after.read, isTrue, reason: 'a rewording is not news');
  });

  test('the platform schedule gets the alerts still ahead, oldest first', () async {
    await addItem('concert', DateTime(2026, 12, 4, 20));
    await scheduler.recompute(now: t0);
    expect(
      [for (final e in system.scheduled) e.dedupeKey],
      ['deadline:concert:24h', 'deadline:concert:1h'],
    );
  });

  test('fireNow stores an alert that is already sent, shows it, and never repeats a key', () async {
    await addItem('concert', DateTime(2026, 12, 4, 20));
    final sample = NotificationScheduler.sampleFor(
      items: await items.watchAll().first,
      cards: await cards.watchAll().first,
      now: t0,
    )!;
    expect(sample.title, 'Go to the concert');
    expect(sample.contextLine, contains('from your note on Nov 28'));

    final a = await withClock(Clock.fixed(t0), () => scheduler.fireNow(sample));
    final b = await withClock(Clock.fixed(t0), () => scheduler.fireNow(sample));
    expect(a.id, isNot(b.id));
    expect(a.scheduledFor, t0.toUtc());
    expect(a.sourceCardId, 'flyer');
    expect(system.shown.length, 2);
    expect((await stored()).length, 2);
  });

  test('the Memory Echo digest never leaves the app', () async {
    final digest = NotificationEvent(
      id: 'e1',
      type: NotificationType.resurfaceDigest,
      title: 'You saved 3 links about design this week',
      contextLine: 'Review them, or compile them into one document.',
      sourceCardId: 'flyer',
      scheduledFor: t0.toUtc(),
    );
    await system.show(digest);
    await system.syncScheduled([digest]);
    expect(system.shown, isEmpty);
    expect(mayLeaveApp(digest), isFalse);
  });

  test('without a vault card there is nothing to attach a demo alert to', () async {
    expect(NotificationScheduler.sampleFor(items: const [], cards: const [], now: t0), isNull);
  });
}
