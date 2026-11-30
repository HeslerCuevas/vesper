import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/bottom_nav.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/capture/capture_widgets.dart';
import 'package:vesper/features/inspection/card_detail_screen.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/stream/card_bodies.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/features/stream/waveform_bars.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

List<MemoryCard> _cards() => [
  makeCard(
    'rain',
    createdAt: DateTime(2025, 11, 19, 20, 12),
    headline: 'The room after rain',
    text:
        'The whole apartment felt rinsed clean. I opened the window and listened to the '
        'gutters for a while.',
  ),
  makeCard(
    'begin',
    createdAt: DateTime(2025, 11, 19, 7, 40),
    headline: 'A softer way to begin',
    text: 'Start with one page before opening the day. Keep the first thought unedited.',
  ),
  makeCard(
    'voice',
    createdAt: DateTime(2025, 11, 18, 18, 18),
    headline: 'Voice note',
    text: 'A short recording from the walk home, with the last light between the trees.',
    voice: true,
  ),
  makeCard(
    'cup',
    createdAt: DateTime(2025, 11, 17, 9, 6),
    headline: 'The blue cup',
    text: 'Found it on the back shelf, still carrying the quiet warmth of breakfast.',
    pinned: true,
  ),
  makeCard(
    'long',
    createdAt: DateTime(2025, 10, 2, 11, 0),
    headline: 'A very long headline that keeps going well past two lines on a narrow screen',
    text:
        'An excerpt that is long enough to need an ellipsis because it keeps going and '
        'going about nothing in particular, which is exactly what this test needs it to do '
        'so that the third line is cut short.',
  ),
];

void stream(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

Future<VesperDatabase> _pumpStream(
  WidgetTester tester, {
  List<MemoryCard>? cards,
  TestScreen screen = TestScreen.desktop,
  double scale = 1.0,

  /// Unpins every card, so the grid tests see one plain stream (the Pinned lane has its own
  /// tests in 	riage_test.dart).
  bool flat = false,
}) async {
  final db = memoryDatabase();
  final repo = CardRepository(db, MediaStore(db));
  final shown = cards ?? _cards();
  await tester.runAsync(
    () => storeAll(repo, flat ? [for (final c in shown) c.copyWith(isPinned: false)] : shown),
  );
  await pumpVesper(tester, screen: screen, textScale: scale, database: db);
  for (var i = 0; i < 3; i++) {
    await _settle(tester);
  }
  return db;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

/// Pumps long enough for new database streams to deliver their first value.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Finder _inCards(String text) =>
    find.descendant(of: find.byType(IndexCard), matching: find.text(text));

Future<void> _openAll(WidgetTester tester) async {
  _container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
  await _settle(tester);
}

void main() {
  group('layout at the judged sizes', () {
    for (final scale in [1.0, 1.3]) {
      for (final screen in TestScreen.values) {
        stream('${screen.label} at ${scale}x: no overflow, right columns', (tester) async {
          await _pumpStream(tester, flat: true, screen: screen, scale: scale);
          await _openAll(tester);
          expect(tester.takeException(), isNull);

          final cards = find.byType(IndexCard);
          expect(cards, findsWidgets);
          final first = tester.getTopLeft(cards.at(0));
          final second = tester.getTopLeft(cards.at(1));
          if (screen == TestScreen.phone) {
            expect(second.dx, first.dx, reason: 'one column on phones');
            expect(second.dy, greaterThan(first.dy));
          } else {
            expect(second.dy, first.dy, reason: 'two columns');
            expect(second.dx, greaterThan(first.dx));
          }
        });
      }
    }

    stream('cards of one row share a height on desktop', (tester) async {
      await _pumpStream(tester, flat: true);
      await _openAll(tester);
      final cards = find.byType(IndexCard);
      expect(tester.getSize(cards.at(0)).height, tester.getSize(cards.at(1)).height);
      expect(tester.getSize(cards.at(2)).height, tester.getSize(cards.at(3)).height);
    });

    stream('the gap is 20 dp on desktop and 16 dp on phones', (tester) async {
      await _pumpStream(tester, flat: true);
      await _openAll(tester);
      final cards = find.byType(IndexCard);
      final a = tester.getRect(cards.at(0));
      final b = tester.getRect(cards.at(1));
      final c = tester.getRect(cards.at(2));
      expect(b.left - a.right, 20);
      expect(c.top - a.bottom, 20);
    });

    stream('phones use a 16 dp gap', (tester) async {
      await _pumpStream(tester, flat: true, screen: TestScreen.phone);
      await _openAll(tester);
      final cards = find.byType(IndexCard);
      final a = tester.getRect(cards.at(0));
      final b = tester.getRect(cards.at(1));
      expect(b.top - a.bottom, 16);
    });
  });

  group('index card', () {
    stream('shows title, excerpt and a quiet timestamp, and nothing else', (tester) async {
      await _pumpStream(tester);
      expect(
        find.descendant(of: find.byType(IndexCard), matching: find.text('Today, 8:12 PM')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(IndexCard), matching: find.text('Today, 7:40 AM')),
        findsOneWidget,
      );
      // The rain card: title, excerpt and timestamp inside the card.
      final rain = find.widgetWithText(IndexCard, 'The room after rain');
      expect(rain, findsOneWidget);
      expect(find.descendant(of: rain, matching: find.byType(Chip)), findsNothing);
      expect(find.descendant(of: rain, matching: find.byType(Switch)), findsNothing);
      expect(find.descendant(of: rain, matching: find.byType(MiniEvp)), findsNothing);
    });

    stream('a long title and excerpt are truncated, not overflowed', (tester) async {
      await _pumpStream(tester, screen: TestScreen.phone, scale: 1.3);
      await _openAll(tester);
      await tester.dragUntilVisible(
        find.textContaining('A very long headline'),
        find.byType(CustomScrollView).first,
        const Offset(0, -300),
      );
      expect(tester.takeException(), isNull);
    });

    stream('a voice note shows the waveform', (tester) async {
      await _pumpStream(tester);
      await _openAll(tester);
      final voice = find.widgetWithText(IndexCard, 'Voice note');
      expect(find.descendant(of: voice, matching: find.byType(MiniEvp)), findsOneWidget);
      expect(find.descendant(of: voice, matching: find.byType(CustomPaint)), findsWidgets);
      expect(find.text('Yesterday, 6:18 PM'), findsOneWidget);
    });

    test('the waveform is stable and within range', () {
      final a = waveformHeights('card-1');
      expect(a, waveformHeights('card-1'));
      expect(a, isNot(waveformHeights('card-2')));
      expect(a.every((h) => h >= 0.2 && h <= 1.0), isTrue);
      expect(a, hasLength(30));
    });
  });

  group('tabs', () {
    stream('Today shows only today, All shows everything, Pinned shows pins', (tester) async {
      await _pumpStream(tester);
      expect(find.byType(IndexCard), findsNWidgets(2));
      expect(_inCards('The blue cup'), findsNothing);

      await tester.tap(find.text('All memories'));
      await _settle(tester);
      expect(_inCards('The blue cup'), findsOneWidget);
      expect(_inCards('Voice note'), findsOneWidget);

      await tester.tap(find.descendant(of: find.byType(StreamTabs), matching: find.text('Pinned')));
      await _settle(tester);
      expect(find.byType(IndexCard), findsOneWidget);
      expect(_inCards('The blue cup'), findsOneWidget);
    });

    stream('empty tabs say something warm', (tester) async {
      await _pumpStream(tester, cards: const []);
      expect(find.textContaining('Nothing kept yet today'), findsOneWidget);
      await tester.tap(find.text('Pinned'));
      await _settle(tester);
      expect(find.textContaining('Pin a memory'), findsOneWidget);
    });

    test('cardsForTab sorts newest first', () {
      final cards = _cards().reversed.toList();
      final all = cardsForTab(cards, StreamTab.all, _now);
      expect(all.first.id, 'rain');
      expect(all.last.id, 'long');
    });

    test('There is no archive tab', () {
      expect(StreamTab.values.map((t) => t.label), ['Today', 'All memories', 'Pinned']);
    });
  });

  group('capture surface', () {
    stream('the active tab has a terracotta underline as wide as its label', (tester) async {
      await _pumpStream(tester);
      final underline = find.descendant(
        of: find.byType(StreamTabs),
        matching: find.byWidgetPredicate(
          (w) =>
              w is AnimatedContainer &&
              (w.decoration as BoxDecoration?)?.color == VesperColors.accent,
        ),
      );
      expect(underline, findsOneWidget);
      final label = tester.getSize(
        find.descendant(of: find.byType(StreamTabs), matching: find.text('Today')),
      );
      final size = tester.getSize(underline);
      expect(size.height, 2);
      expect(size.width, closeTo(label.width, 1));
    });

    stream('phones have a Capture button in the top bar that focuses the dock', (tester) async {
      await _pumpStream(tester, screen: TestScreen.phone);
      final button = find.byWidgetPredicate((w) => w is QuietIconButton && w.filled);
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(CaptureSurface), findsOneWidget);
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
      expect(container.read(captureFocusNodeProvider).hasFocus, isTrue);
    });

    stream('phones dock the capture surface above the bottom bar, always on screen', (
      tester,
    ) async {
      await _pumpStream(tester, screen: TestScreen.phone);
      final dock = find.byType(CaptureSurface);
      expect(dock, findsOneWidget);
      expect(tester.widget<CaptureSurface>(dock).dock, isTrue);
      expect(find.text('Write a memory'), findsOneWidget);
      // Scrolling the stream does not move the dock.
      final before = tester.getTopLeft(dock);
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
      await tester.pump();
      expect(tester.getTopLeft(dock), before);
      // It sits above the bottom bar, not under it.
      final nav = find.byType(VesperBottomNav);
      expect(tester.getBottomLeft(dock).dy, lessThanOrEqualTo(tester.getTopLeft(nav).dy));
    });

    stream('the privacy line is stated once, at the end of the phone stream', (tester) async {
      await _pumpStream(tester, screen: TestScreen.phone);
      await tester.dragUntilVisible(
        find.text('Saved privately on this device'),
        find.byType(CustomScrollView).first,
        const Offset(0, -300),
      );
      expect(find.text('Saved privately on this device'), findsOneWidget);
    });

    stream('desktop has the capture bar docked to the stream and a Capture button on top', (
      tester,
    ) async {
      await _pumpStream(tester);
      expect(tester.widget<CaptureSurface>(find.byType(CaptureSurface)).dock, isFalse);
      expect(find.text('Capture'), findsNWidgets(2));
      expect(find.text('Search memories'), findsOneWidget);
    });

    stream('the capture field takes typed text', (tester) async {
      await _pumpStream(tester, screen: TestScreen.phone);
      await tester.enterText(find.byType(TextField).last, 'remember the milk');
      expect(find.text('remember the milk'), findsOneWidget);
    });
  });
  group('greeting', () {
    stream('desktop greets by time of day with no name', (tester) async {
      await _pumpStream(tester);
      expect(find.text('Good evening.'), findsOneWidget);
      expect(find.textContaining('Anna'), findsNothing);
    });

    stream('phones show the hero line', (tester) async {
      await _pumpStream(tester, screen: TestScreen.phone);
      expect(find.text('Keep the moments that matter.'), findsOneWidget);
    });
  });

  group('detail drawer', () {
    stream('opens on the newest memory and follows the selection', (tester) async {
      await _pumpStream(tester);
      expect(find.byType(InspectionView), findsOneWidget);
      final drawer = find.byType(InspectionView);
      expect(
        find.descendant(of: drawer, matching: find.text('The room after rain')),
        findsOneWidget,
      );
      expect(find.descendant(of: drawer, matching: find.text('From today')), findsOneWidget);

      await tester.tap(find.widgetWithText(IndexCard, 'A softer way to begin'));
      await _settle(tester);
      expect(
        find.descendant(of: drawer, matching: find.text('A softer way to begin')),
        findsOneWidget,
      );
    });

    stream('the drawer skips a note that is about to fade away', (tester) async {
      await _pumpStream(
        tester,
        cards: [
          makeCard(
            'fading',
            createdAt: DateTime(2025, 11, 19, 21, 28),
            headline: 'Parking: level 3, row F',
            text: 'Parked on level 3.',
            expiresAt: DateTime(2025, 11, 19, 21, 38),
          ),
          ..._cards(),
        ],
      );
      final drawer = find.byType(InspectionView);
      expect(
        find.descendant(of: drawer, matching: find.text('The room after rain')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: drawer, matching: find.text('Parking: level 3, row F')),
        findsNothing,
      );
    });

    stream('Esc closes it and it stays closed', (tester) async {
      await _pumpStream(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(find.text('Choose a memory to read it here.'), findsOneWidget);
      await _settle(tester);
      expect(find.text('Choose a memory to read it here.'), findsOneWidget);
    });

    stream('the Pin row keeps a memory close and is saved', (tester) async {
      final db = await _pumpStream(tester);
      expect(find.text('Keep this close to the surface'), findsOneWidget);
      expect(find.textContaining('Archive'), findsNothing);
      await tester.tap(find.byType(Switch));
      await _settle(tester);
      final repo = CardRepository(db, MediaStore(db));
      final saved = await tester.runAsync(() => repo.get('rain'));
      expect(saved!.isPinned, isTrue);
    });

    stream('opening a memory resets its decay', (tester) async {
      final old = makeCard(
        'old',
        createdAt: DateTime(2025, 11, 1, 9),
        headline: 'Old memory',
        text: 'Written weeks ago.',
      );
      final db = await _pumpStream(tester, cards: [old]);
      await _openAll(tester);
      await tester.tap(find.widgetWithText(IndexCard, 'Old memory'));
      await _settle(tester);
      final repo = CardRepository(db, MediaStore(db));
      final saved = await tester.runAsync(() => repo.get('old'));
      expect(saved!.lastInteractedAt.isAfter(old.lastInteractedAt), isTrue);
    });

    stream('Edit changes the title and marks it user edited', (tester) async {
      final db = await _pumpStream(tester);
      await tester.tap(find.text('Edit'));
      await _settle(tester);
      // The title field comes first; editing also opens the tags field below it.
      final field = find
          .descendant(of: find.byType(InspectionView), matching: find.byType(TextField))
          .first;
      await tester.enterText(field, 'After the rain');
      await tester.tap(find.text('Save'));
      await _settle(tester);
      final repo = CardRepository(db, MediaStore(db));
      final saved = await tester.runAsync(() => repo.get('rain'));
      expect(saved!.headline, 'After the rain');
      expect(saved.userEdited?.headline, isTrue);
      // The original text is untouched (GR-04).
      expect(saved.rawInputs.first.text, startsWith('The whole apartment'));
    });
  });

  group('opening a memory by layout', () {
    stream('phones open a full-screen route and can go back', (tester) async {
      await _pumpStream(tester, screen: TestScreen.phone);
      await tester.tap(find.widgetWithText(IndexCard, 'The room after rain'));
      await _settle(tester);
      expect(find.text('Keep this close to the surface'), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
      await tester.tap(
        find.descendant(of: find.byType(CardDetailScreen), matching: find.byType(QuietIconButton)),
      );
      await _settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CardDetailScreen), findsNothing);
      expect(find.text('Keep this close to the surface'), findsNothing);
      expect(
        ProviderScope.containerOf(tester.element(find.byType(VesperShell))).read(routerProvider),
        isNotNull,
      );
    });

    stream('tablets open a bottom sheet', (tester) async {
      await _pumpStream(tester);
      tester.view.physicalSize = const Size(800, 1000);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(IndexCard, 'The room after rain'));
      await _settle(tester);
      expect(find.text('Keep this close to the surface'), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
    });
  });
}
