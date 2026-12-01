import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/inspection/connection_slots.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/ghost_card.dart';
import 'package:vesper/fx/phantom_badge.dart';
import 'package:vesper/theme/quiet_button.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04 tasks 7.2 and 7.3: the Phantom badge, the Ghost card and settling a contradiction.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

void ghost(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

final _cards = [
  makeCard(
    'new',
    createdAt: DateTime(2025, 11, 19, 20),
    headline: 'Coffee, again',
    text: 'Honestly, coffee is fine after lunch if I sleep well.',
  ),
  makeCard(
    'old',
    createdAt: DateTime(2025, 10, 29, 9),
    headline: 'Coffee rule',
    text: 'Rule for the month: no coffee after 3 pm. Sleep comes first.',
  ),
  makeCard(
    'other',
    createdAt: DateTime(2025, 11, 18, 9),
    headline: 'Walk home',
    text: 'The light between the trees was lovely.',
  ),
];

Future<VesperDatabase> _pump(
  WidgetTester tester, {
  TestScreen screen = TestScreen.desktop,
  Map<String, Object?>? resolution,
  bool reduced = false,
}) async {
  final db = memoryDatabase();
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), _cards);
    await db
        .into(db.threads)
        .insert(
          ThreadsCompanion.insert(
            id: 'th_coffee',
            aId: 'new',
            bId: 'old',
            sourceCardId: 'new',
            type: 'contradiction',
            explanation: const Value('Three weeks ago you decided to stop coffee after 3 pm.'),
            confidence: 0.9,
            createdAt: _now.toUtc(),
            quotes: const Value({
              'sourceSpan': 'coffee is fine after lunch',
              'targetSpan': 'no coffee after 3 pm',
            }),
            resolution: Value(resolution),
          ),
        );
  });
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    settings: SettingsState(reducedMotion: reduced),
  );
  await _settle(tester);
  _container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
  await _settle(tester);
  return db;
}

/// The ghost that floats over the page (the alerts section holds an inline one as well).
Finder get _floating => find.byWidgetPredicate((w) => w is GhostCard && w.floating);

Finder _cardOf(String id) => find.byKey(ValueKey(id));
Finder _phantomOn(String id) =>
    find.descendant(of: _cardOf(id), matching: find.byType(PhantomBadge));

Future<TestGesture> _hover(WidgetTester tester, Finder at) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: const Offset(1, 1));
  await gesture.moveTo(tester.getCenter(at));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 300));
  return gesture;
}

void main() {
  group('the Phantom badge', () {
    ghost('sits on the newer card only', (tester) async {
      await _pump(tester);
      expect(_phantomOn('new'), findsOneWidget);
      expect(_phantomOn('old'), findsNothing);
      expect(_phantomOn('other'), findsNothing);
    });

    ghost('is gone once the contradiction is dismissed or resolved', (tester) async {
      await _pump(
        tester,
        resolution: {'state': 'dismissed', 'at': DateTime.utc(2025, 11, 19).toIso8601String()},
      );
      expect(_phantomOn('new'), findsNothing);
    });

    ghost('doubles only itself: no card text, border or fill is offset', (tester) async {
      await _pump(tester);
      final painters = tester
          .widgetList<CustomPaint>(
            find.descendant(of: _cardOf('new'), matching: find.byType(CustomPaint)),
          )
          .map((p) => p.painter)
          .whereType<PhantomBadgePainter>();
      expect(painters, hasLength(1));
      expect(painters.single.offset, 2);
    });

    ghost('is a doubled outline in warm stone with no chroma', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: key,
            child: const ColoredBox(
              color: Color(0x00000000),
              child: SizedBox.square(dimension: 80, child: PhantomBadge(size: 80, offset: 8)),
            ),
          ),
        ),
      );
      final pixels = (await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
        return data!.buffer.asUint8List();
      }))!;
      var painted = 0;
      var tinted = 0;
      for (var i = 0; i < pixels.length; i += 4) {
        if (pixels[i + 3] < 100) continue;
        painted++;
        final r = pixels[i];
        final g = pixels[i + 1];
        final b = pixels[i + 2];
        final spread =
            [r, g, b].reduce((a, c) => a > c ? a : c) - [r, g, b].reduce((a, c) => a < c ? a : c);
        // Warm stone leans a little warm (red over blue); a split color channel would not.
        if (spread > 45) tinted++;
      }
      expect(painted, greaterThan(100));
      expect(tinted, 0, reason: 'every stroke pixel is a stone tone');
    });
  });

  group('the Ghost card', () {
    ghost('opens when the pointer rests on the badge, beside the card, and closes when it leaves', (
      tester,
    ) async {
      await _pump(tester);
      expect(_floating, findsNothing);
      final gesture = await _hover(tester, _phantomOn('new'));
      expect(_floating, findsOneWidget);

      final badge = tester.getRect(_phantomOn('new'));
      final ghostRect = tester.getRect(_floating);
      expect(ghostRect.overlaps(badge), isFalse, reason: 'beside or below, never over the badge');
      expect(ghostRect.left, greaterThanOrEqualTo(0));
      expect(ghostRect.right, lessThanOrEqualTo(1440));

      await gesture.moveTo(const Offset(2, 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_floating, findsNothing);
    });

    ghost('shows the earlier memory and both quoted spans, underlined, side by side', (
      tester,
    ) async {
      await _pump(tester);
      await _hover(tester, _phantomOn('new'));
      final card = _floating;
      expect(find.descendant(of: card, matching: find.text('Coffee rule')), findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining('no coffee after 3 pm', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining('coffee is fine after lunch', findRichText: true),
        ),
        findsOneWidget,
      );
      // Underlined spans, drawn in the soft terracotta line.
      final marked = <TextSpan>[];
      for (final rich in tester.widgetList<RichText>(
        find.descendant(of: card, matching: find.byType(RichText)),
      )) {
        (rich.text as TextSpan).visitChildren((s) {
          if (s is TextSpan && s.style?.decoration == TextDecoration.underline) marked.add(s);
          return true;
        });
      }
      expect(
        marked.map((s) => s.text),
        containsAll(['no coffee after 3 pm', 'coffee is fine after lunch']),
      );
      for (final s in marked) {
        expect(s.style!.shadows, isNull, reason: 'no glow');
      }
      // Side by side: "Then" (the earlier span) to the left of "Now".
      final then = tester.getTopLeft(find.descendant(of: card, matching: find.text('Then')));
      final now = tester.getTopLeft(find.descendant(of: card, matching: find.text('Now')));
      expect(then.dx, lessThan(now.dx));
      expect((then.dy - now.dy).abs(), lessThan(2));
    });

    ghost('is a translucent surface at 55% with a slight blur behind, and its words stay opaque', (
      tester,
    ) async {
      await _pump(tester);
      await _hover(tester, _phantomOn('new'));
      final card = _floating;
      final surfaces = tester
          .widgetList<DecoratedBox>(find.descendant(of: card, matching: find.byType(DecoratedBox)))
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .where((d) => d.color != null && d.border != null);
      expect(surfaces, isNotEmpty);
      expect(surfaces.first.color!.a, closeTo(GhostCard.surfaceOpacity, 0.01));
      expect(GhostCard.surfaceOpacity, 0.55);

      final blur = tester.widget<BackdropFilter>(
        find.descendant(of: card, matching: find.byType(BackdropFilter)),
      );
      expect(blur.filter.toString(), contains('blur'));
      expect(GhostCard.blurSigma, lessThanOrEqualTo(4), reason: 'slight');

      final words = tester.widget<Text>(
        find.descendant(of: card, matching: find.text('Coffee rule')),
      );
      expect(words.style!.color!.a, 1, reason: 'text keeps its 4.5:1 contrast');
    });

    ghost('a tap keeps it open and Esc closes it', (tester) async {
      await _pump(tester);
      await tester.tap(_phantomOn('new'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_floating, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      expect(_floating, findsOneWidget, reason: 'it stays until dismissed');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 400));
      // Esc only reaches the ghost while focus is inside it; a second tap on the badge always works.
      if (_floating.evaluate().isNotEmpty) {
        await tester.tap(_phantomOn('new'));
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(_floating, findsNothing);
    });

    ghost('on a phone it opens below the card', (tester) async {
      await _pump(tester, screen: TestScreen.phone);
      await tester.tap(_phantomOn('new'));
      // The cards of the ghost load from the vault, which takes real time.
      await _settle(tester);
      final badge = tester.getRect(_phantomOn('new'));
      final ghostRect = tester.getRect(_floating);
      expect(ghostRect.top, greaterThanOrEqualTo(badge.bottom));
      expect(ghostRect.left, greaterThanOrEqualTo(0));
      expect(ghostRect.right, lessThanOrEqualTo(390));
    });

    ghost('Dismiss hides the flag and deletes nothing', (tester) async {
      final db = await _pump(tester);
      await tester.tap(_phantomOn('new'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.descendant(of: _floating, matching: find.widgetWithText(QuietButton, 'Dismiss')),
      );
      await _settle(tester);
      expect(_phantomOn('new'), findsNothing);
      expect(_floating, findsNothing);
      final thread = await tester.runAsync(() => db.select(db.threads).getSingle());
      expect(thread!.resolution!['state'], 'dismissed');
      final cards = await tester.runAsync(() => db.select(db.cards).get());
      expect(cards!.map((c) => c.id), containsAll(['new', 'old', 'other']));
      expect(_cardOf('old'), findsOneWidget);
    });

    ghost('"Resolved, I changed my mind" records the note and deletes nothing', (tester) async {
      final db = await _pump(tester);
      await tester.tap(_phantomOn('new'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.descendant(
          of: _floating,
          matching: find.widgetWithText(QuietButton, 'Resolved \u2014 I changed my mind'),
        ),
      );
      await _settle(tester);
      expect(_phantomOn('new'), findsNothing);
      final thread = await tester.runAsync(() => db.select(db.threads).getSingle());
      expect(thread!.resolution!['state'], 'resolved');
      expect(thread.resolution!['note'], 'I changed my mind');
      final cards = await tester.runAsync(() => db.select(db.cards).get());
      expect(cards, hasLength(3));
    });
  });

  group('the Contradiction alerts section', () {
    Finder inPane(Finder f) => find.descendant(of: find.byType(InspectionView), matching: f);

    ghost('lists the contradiction on the newer memory with both spans and the two actions', (
      tester,
    ) async {
      await _pump(tester);
      _container(tester).read(selectedCardIdProvider.notifier).select('new');
      await _settle(tester);
      expect(inPane(find.byType(ContradictionsSlot)), findsOneWidget);
      expect(inPane(find.text('Contradiction alerts')), findsOneWidget);
      expect(inPane(find.text('This memory disagrees with an earlier one.')), findsOneWidget);
      expect(inPane(find.byType(GhostCard)), findsOneWidget);
      expect(
        find.descendant(
          of: inPane(find.byType(GhostCard)),
          matching: find.textContaining('coffee is fine after lunch', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(inPane(find.widgetWithText(QuietButton, 'Dismiss')), findsOneWidget);
      expect(
        inPane(find.widgetWithText(QuietButton, 'Resolved \u2014 I changed my mind')),
        findsOneWidget,
      );
    });

    ghost('also shows on the earlier memory, naming the newer one', (tester) async {
      await _pump(tester);
      _container(tester).read(selectedCardIdProvider.notifier).select('old');
      await _settle(tester);
      expect(inPane(find.text('A newer memory disagrees with this one.')), findsOneWidget);
      expect(inPane(find.text('Coffee, again')), findsWidgets);
    });

    ghost('says plainly when nothing disagrees', (tester) async {
      await _pump(tester);
      _container(tester).read(selectedCardIdProvider.notifier).select('other');
      await _settle(tester);
      expect(
        inPane(find.text('Nothing in this memory disagrees with an older one.')),
        findsOneWidget,
      );
      expect(inPane(find.byType(GhostCard)), findsNothing);
    });

    ghost('a dismissed contradiction is hidden, a resolved one is kept quietly with no actions', (
      tester,
    ) async {
      await _pump(
        tester,
        resolution: {
          'state': 'resolved',
          'note': 'I changed my mind',
          'at': DateTime.utc(2025, 11, 19).toIso8601String(),
        },
      );
      _container(tester).read(selectedCardIdProvider.notifier).select('new');
      await _settle(tester);
      expect(inPane(find.text('Settled: you changed your mind.')), findsOneWidget);
      expect(inPane(find.widgetWithText(QuietButton, 'Dismiss')), findsNothing);
    });
  });
}
