import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/expiry/expiry_controls.dart';
import 'package:vesper/features/expiry/expiry_providers.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/lane_header.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/features/triage/card_menu.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 03 task 6.1: expiry presets, the Expiring lane and the live countdown. The lanes
/// themselves are pure (`lanesFor`) and tested without a UI first.
final _now = DateTime(2025, 11, 19, 21, 30);

MemoryCard _card(
  String id,
  String headline, {
  DateTime? at,
  Duration? expiresIn,
  bool pinned = false,
}) => makeCard(
  id,
  createdAt: at ?? DateTime(2025, 11, 19, 20, 12),
  headline: headline,
  text: 'Text of $headline.',
  pinned: pinned,
  expiresAt: expiresIn == null ? null : _now.add(expiresIn),
);

void main() {
  group('ExpiryPreset', () {
    test('2h, 24h and 7d add that long to now; Never clears', () {
      final t = DateTime.utc(2026, 11, 29, 12);
      expect(ExpiryPreset.twoHours.at(t), t.add(const Duration(hours: 2)));
      expect(ExpiryPreset.day.at(t), t.add(const Duration(hours: 24)));
      expect(ExpiryPreset.week.at(t), t.add(const Duration(days: 7)));
      expect(ExpiryPreset.never.at(t), isNull);
      expect(ExpiryPreset.values.map((p) => p.label), ['2h', '24h', '7d', 'Never']);
    });
  });

  group('lanesFor', () {
    final cards = [
      _card('rain', 'Rain'),
      _card('late', 'Late', expiresIn: const Duration(days: 2)),
      _card('soon', 'Soon', expiresIn: const Duration(minutes: 8)),
      _card('cup', 'Cup', at: DateTime(2025, 11, 17, 9), pinned: true),
      _card(
        'both',
        'Pinned and expiring',
        at: DateTime(2025, 11, 10),
        pinned: true,
        expiresIn: const Duration(hours: 5),
      ),
      _card('old', 'Old', at: DateTime(2025, 10, 2)),
    ];

    List<String> ids(List<MemoryCard> l) => [for (final c in l) c.id];

    test('Expiring is every expiring card, soonest first, whatever its age', () {
      final today = lanesFor(cards, StreamTab.today, _now);
      expect(ids(today.expiring), ['soon', 'both', 'late']);
      expect(ids(lanesFor(cards, StreamTab.all, _now).expiring), ['soon', 'both', 'late']);
    });

    test('Pinned floats on All memories only, and holds no expiring card', () {
      expect(lanesFor(cards, StreamTab.today, _now).pinned, isEmpty);
      final all = lanesFor(cards, StreamTab.all, _now);
      expect(ids(all.pinned), ['cup']);
      expect(ids(all.expiring), isNot(contains('cup')));
    });

    test('a pinned card that expires stays in the Expiring lane: pinning never cancels it', () {
      final all = lanesFor(cards, StreamTab.all, _now);
      expect(ids(all.expiring), contains('both'));
      expect(ids(all.pinned), isNot(contains('both')));
    });

    test('every card is in exactly one place', () {
      final all = lanesFor(cards, StreamTab.all, _now);
      expect(ids(all.ordered)..sort(), ids(cards)..sort());
      expect(ids(all.ordered).toSet(), hasLength(cards.length));
    });

    test('the Pinned tab lists every pinned card, with no lanes', () {
      final pinned = lanesFor(cards, StreamTab.pinned, _now);
      expect(pinned.expiring, isEmpty);
      expect(pinned.pinned, isEmpty);
      expect(ids(pinned.rest), unorderedEquals(['cup', 'both']));
    });

    test('Today keeps only today\'s cards in the stream', () {
      final today = lanesFor(cards, StreamTab.today, _now);
      expect(ids(today.rest), ['rain']);
    });

    test('on-screen order is expiring, pinned, then the rest', () {
      expect(ids(lanesFor(cards, StreamTab.all, _now).ordered), [
        'soon',
        'both',
        'late',
        'cup',
        'rain',
        'old',
      ]);
    });
  });

  group('ExpiryNote text', () {
    test('a phrase above an hour, mm:ss below, never a negative time', () {
      String at(Duration left) => ExpiryNote.textFor(_now.add(left), now: _now);
      expect(at(const Duration(hours: 5, minutes: 10)), 'Expires in 5 hours');
      expect(at(const Duration(days: 2, hours: 3)), 'Expires in 2 days');
      expect(at(const Duration(minutes: 59, seconds: 59)), 'Expires in 59:59');
      expect(at(const Duration(minutes: 9, seconds: 41)), 'Expires in 09:41');
      expect(at(Duration.zero), 'Expires in 00:00');
      expect(at(const Duration(minutes: -3)), 'Expires in 00:00', reason: 'overdue clamps');
    });
  });

  group('in the app', () {
    late DateTime clockNow;

    /// One mouse per test, so moving it away and back re-triggers the hover.
    TestGesture? mouse;

    /// Pumps the stream with [cards] on a clock this test can move.
    Future<(VesperDatabase, CardRepository)> pump(
      WidgetTester tester,
      List<MemoryCard> cards,
    ) async {
      final db = memoryDatabase();
      final repo = CardRepository(db, MediaStore(db));
      await tester.runAsync(() => storeAll(repo, cards));
      await pumpVesper(tester, database: db);
      await settle(tester);
      return (db, repo);
    }

    void inApp(String name, Future<void> Function(WidgetTester tester) body) =>
        testWidgets(name, (tester) async {
          clockNow = _now;
          mouse = null;
          // A desktop: hovering a card shows its controls.
          debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          try {
            await withClock(Clock(() => clockNow), () => body(tester));
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });

    ProviderContainer container(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

    List<String> cardOrder(WidgetTester tester) => [
      for (final c in tester.widgetList<IndexCard>(find.byType(IndexCard))) c.cardId,
    ];

    final expiring = [
      _card('rain', 'The room after rain'),
      _card('parking', 'Parking spot', expiresIn: const Duration(hours: 2)),
      _card('wifi', 'Cafe wifi password', expiresIn: const Duration(minutes: 25)),
    ];

    inApp('the Expiring lane floats on top, soonest first, with live countdowns', (tester) async {
      await pump(tester, expiring);
      expect(cardOrder(tester), ['wifi', 'parking', 'rain']);
      expect(find.widgetWithText(LaneHeader, 'Expiring'), findsOneWidget);
      expect(find.text('2 memories'), findsOneWidget);

      // 25 minutes left: a live mm:ss countdown. 2 hours left: a plain phrase.
      expect(find.text('Expires in 25:00'), findsOneWidget);
      expect(find.text('Expires in 2 hours'), findsOneWidget);
      clockNow = _now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Expires in 24:57'), findsOneWidget);
    });

    inApp('the countdown never goes below 00:00 when the time has passed', (tester) async {
      await pump(tester, [
        _card('wifi', 'Cafe wifi password', expiresIn: const Duration(seconds: 2)),
      ]);
      clockNow = _now.add(const Duration(minutes: 5));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Expires in 00:00'), findsOneWidget);
      expect(find.textContaining(RegExp(r'-\d')), findsNothing);
    });

    inApp('a lane folds and unfolds', (tester) async {
      await pump(tester, expiring);
      await tester.tap(
        find.descendant(of: find.byType(LaneHeader), matching: find.text('Expiring')),
      );
      await settle(tester);
      expect(cardOrder(tester), ['rain']);
      expect(find.text('2 memories'), findsOneWidget, reason: 'the count stays on a folded lane');
      await tester.tap(
        find.descendant(of: find.byType(LaneHeader), matching: find.text('Expiring')),
      );
      await settle(tester);
      expect(cardOrder(tester), ['wifi', 'parking', 'rain']);
    });

    inApp('no lane at all when nothing expires', (tester) async {
      await pump(tester, [_card('rain', 'The room after rain')]);
      expect(find.byType(LaneHeader), findsNothing);
    });

    inApp('the Pinned lane is on All memories and folds', (tester) async {
      await pump(tester, [
        _card('rain', 'The room after rain'),
        _card('cup', 'The blue cup', at: DateTime(2025, 11, 17, 9), pinned: true),
      ]);
      expect(find.byType(LaneHeader), findsNothing, reason: 'Today has no Pinned lane');
      container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
      await settle(tester);
      expect(find.widgetWithText(LaneHeader, 'Pinned'), findsOneWidget);
      expect(cardOrder(tester), ['cup', 'rain']);
      await tester.tap(find.descendant(of: find.byType(LaneHeader), matching: find.text('Pinned')));
      await settle(tester);
      expect(cardOrder(tester), ['rain']);
      // The Pinned tab lists them with no lane.
      await tester.tap(find.descendant(of: find.byType(StreamTabs), matching: find.text('Pinned')));
      await settle(tester);
      expect(find.byType(LaneHeader), findsNothing);
      expect(cardOrder(tester), ['cup']);
    });

    /// Hovers card [id] with the mouse so its controls appear.
    Future<void> hover(WidgetTester tester, String id) async {
      if (mouse == null) {
        mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse!.addPointer(location: const Offset(1, 1));
        addTearDown(mouse!.removePointer);
      }
      final card = find.byWidgetPredicate((w) => w is IndexCard && w.cardId == id);
      // Away and back: a card that was rebuilt (it moved into a lane) needs a fresh enter.
      await mouse!.moveTo(const Offset(1, 1));
      await tester.pump();
      await mouse!.moveTo(tester.getCenter(card));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    Future<MemoryCard?> stored(WidgetTester tester, CardRepository repo, String id) async =>
        await tester.runAsync<MemoryCard?>(() => repo.get(id));

    // One app per preset: after a touch tap Flutter drops mouse hover highlights until the
    // pointer moves again, which a real mouse does and this test would have to fake.
    for (final (label, hours) in [('2h', 2), ('24h', 24), ('7d', 24 * 7)]) {
      inApp('the card menu sets "$label" to now plus $hours hours', (tester) async {
        final (_, repo) = await pump(tester, [_card('rain', 'The room after rain')]);
        await hover(tester, 'rain');
        await tester.tap(find.byType(CardMenuButton));
        await frames(tester);
        expect(find.text('Expires in'), findsOneWidget, reason: 'the menu has a quiet heading');
        for (final preset in ['2h', '24h', '7d', 'Never']) {
          expect(find.text(preset), findsOneWidget, reason: 'the menu offers $preset');
        }
        await tester.tap(find.text(label));
        await settle(tester);
        final card = await stored(tester, repo, 'rain');
        expect(card!.expiresAt, clockNow.toUtc().add(Duration(hours: hours)));
        // Expiring now, the card moves into the Expiring lane.
        expect(find.widgetWithText(LaneHeader, 'Expiring'), findsOneWidget);
      });
    }

    inApp('the card menu\'s Never clears the expiry and the lane goes away', (tester) async {
      final (_, repo) = await pump(tester, [
        _card('rain', 'The room after rain'),
        _card('parking', 'Parking spot', expiresIn: const Duration(hours: 2)),
      ]);
      expect(find.widgetWithText(LaneHeader, 'Expiring'), findsOneWidget);
      await hover(tester, 'parking');
      await tester.tap(find.byType(CardMenuButton));
      await frames(tester);
      await tester.tap(find.text('Never'));
      await settle(tester);
      expect((await stored(tester, repo, 'parking'))!.expiresAt, isNull);
      expect(find.byType(LaneHeader), findsNothing);
    });
    inApp('the hover strip of an expiring card has the expiry control', (tester) async {
      final (_, repo) = await pump(tester, [
        _card('parking', 'Parking spot', expiresIn: const Duration(hours: 2)),
      ]);
      await hover(tester, 'parking');
      final control = find.descendant(
        of: find.byType(IndexCard),
        matching: find.byType(ExpiryControl),
      );
      expect(control, findsOneWidget);
      await tester.tap(control);
      await frames(tester);
      await tester.tap(find.text('7d'));
      await settle(tester);
      expect(
        (await stored(tester, repo, 'parking'))!.expiresAt,
        clockNow.toUtc().add(const Duration(days: 7)),
      );
    });

    inApp('pinning does not cancel an expiry', (tester) async {
      final (_, repo) = await pump(tester, [
        _card('parking', 'Parking spot', expiresIn: const Duration(hours: 2)),
      ]);
      final before = (await stored(tester, repo, 'parking'))!.expiresAt;
      await tester.runAsync(() => repo.setPinned('parking', pinned: true));
      await settle(tester);
      expect((await stored(tester, repo, 'parking'))!.expiresAt, before);
    });
  });
}

/// Lets a menu open all the way: the route is pushed on the first frame and animates on the
/// next ones.
Future<void> frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Pumps long enough for database streams to deliver.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}
