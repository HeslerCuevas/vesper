import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/summon_palette.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/search/highlighted_text.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper/features/search/search_filters.dart';
import 'package:vesper/features/search/search_results.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper/theme/swatch_color.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

List<MemoryCard> _cards() => [
  makeCard(
    'pricing',
    createdAt: DateTime(2025, 11, 19, 20, 12),
    headline: 'Pricing models for the app',
    text: 'Three tiers, a free plan, and annual billing with a discount. Ask Carlos about tiers.',
  ).copyWith(
    moodProfile: const MoodProfile(primaryVibe: Vibe.inspired),
    entities: const [Entity(type: EntityType.person, name: 'Carlos')],
  ),
  makeCard(
    'walk',
    createdAt: DateTime(2025, 11, 18, 18, 18),
    headline: 'Walk home',
    text: 'A short recording from the walk home.',
    voice: true,
  ).copyWith(
    entities: const [Entity(type: EntityType.person, name: 'Carlos')],
    moodProfile: const MoodProfile(primaryVibe: Vibe.calm),
    transcriptSegments: const [
      TranscriptSegment(text: 'The light between the trees was lovely', startSec: 0, endSec: 6),
      TranscriptSegment(
        text: 'Then Carlos called about the invoice for the printer',
        startSec: 102,
        endSec: 110,
      ),
    ],
  ),
  makeCard(
    'cup',
    createdAt: DateTime(2025, 11, 17, 9, 6),
    headline: 'The blue cup',
    text: 'Found it on the back shelf, still carrying the quiet warmth of breakfast.',
  ),
];

Future<void> _pump(WidgetTester tester, {TestScreen screen = TestScreen.desktop}) async {
  final db = memoryDatabase();
  final repo = CardRepository(db, MediaStore(db));
  await tester.runAsync(() => storeAll(repo, _cards()));
  await pumpVesper(tester, screen: screen, database: db);
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Lets the debounce, the SQL and the state updates finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
  }
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(of: find.byType(SearchField), matching: find.byType(TextField)),
    text,
  );
  await _settle(tester);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SearchField)));

void search(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

void main() {
  group('the search field and results', () {
    search('typing shows matching memories and hides the stream', (tester) async {
      await _pump(tester);
      expect(find.byType(IndexCard), findsOneWidget, reason: 'the Today tab holds one memory');
      await _type(tester, 'pricing');
      expect(find.byType(SearchResultCard), findsOneWidget);
      expect(find.text('Good evening.'), findsNothing, reason: 'results replace the hero');
      expect(find.text('1 memory'), findsOneWidget);
    });

    search('the matched words are underlined, with no glow', (tester) async {
      await _pump(tester);
      await _type(tester, 'tiers');
      final highlighted = tester
          .widgetList<HighlightedText>(find.byType(HighlightedText))
          .where((h) => h.spans.isNotEmpty)
          .toList();
      expect(highlighted, isNotEmpty);
      final shown = highlighted.first;
      expect(shown.spans.map((s) => s.slice(shown.text)), ['tiers', 'tiers']);
      final matched = <TextSpan>[];
      for (final rich in tester.widgetList<RichText>(
        find.descendant(of: find.byType(HighlightedText), matching: find.byType(RichText)),
      )) {
        (rich.text as TextSpan).visitChildren((s) {
          if (s is TextSpan && s.style?.decoration == TextDecoration.underline) matched.add(s);
          return true;
        });
      }
      expect(matched, isNotEmpty);
      for (final s in matched) {
        expect(s.style!.decorationColor!.a, lessThan(1));
        expect(s.style!.shadows, isNull);
      }
    });

    search('a headline match underlines the title and keeps the excerpt', (tester) async {
      await _pump(tester);
      await _type(tester, 'pricing');
      final texts = [
        for (final h in tester.widgetList<HighlightedText>(find.byType(HighlightedText))) h.text,
      ];
      expect(texts, contains('Pricing models for the app'));
      expect(
        texts.where((t) => t == 'Pricing models for the app'),
        hasLength(1),
        reason: 'the title is not repeated as a snippet',
      );
      expect(texts.any((t) => t.startsWith('Three tiers')), isTrue);
    });
    search('a transcript match shows the snippet and a play chip with the time', (tester) async {
      await _pump(tester);
      await _type(tester, 'printer');
      expect(find.byType(SearchResultCard), findsOneWidget);
      expect(find.text('01:42'), findsOneWidget);
      expect(find.bySemanticsLabel('Play from 01:42'), findsOneWidget);
    });

    search('nothing matching says so quietly', (tester) async {
      await _pump(tester);
      await _type(tester, 'zanzibar');
      expect(find.byType(SearchResultCard), findsNothing);
      expect(find.textContaining('Nothing matches that yet'), findsOneWidget);
    });

    search('Esc clears the query and brings the stream back', (tester) async {
      await _pump(tester);
      await _type(tester, 'pricing');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(find.text('Good evening.'), findsOneWidget);
      expect(_container(tester).read(searchControllerProvider).query, isEmpty);
    });

    search('the clear button empties the field', (tester) async {
      await _pump(tester);
      await _type(tester, 'pricing');
      await tester.tap(find.bySemanticsLabel('Clear search'));
      await _settle(tester);
      expect(find.byType(SearchResultCard), findsNothing);
      expect(_container(tester).read(searchControllerProvider).active, isFalse);
    });
  });

  group('interpreted filter chips (Requirement 2.5)', () {
    search('"voice notes mentioning Carlos" shows icon chips and can drop one', (tester) async {
      await _pump(tester);
      await _type(tester, 'voice notes mentioning Carlos');
      expect(find.byType(InterpretedChip), findsNWidgets(2));
      expect(find.text('Voice notes'), findsOneWidget);
      expect(find.text('Carlos'), findsOneWidget);
      expect(find.byType(SearchResultCard), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Remove filter: Voice notes'));
      await _settle(tester);
      expect(find.byType(InterpretedChip), findsOneWidget);
      expect(find.byType(SearchResultCard), findsNWidgets(2));
    });

    search('chips carry no emoji and no middot', (tester) async {
      await _pump(tester);
      await _type(tester, 'voice notes mentioning Carlos');
      final emoji = RegExp(
        '[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u00B7\u2022]',
        unicode: true,
      );
      for (final chip in tester.widgetList<InterpretedChip>(find.byType(InterpretedChip))) {
        expect(emoji.hasMatch(chip.filter.label), isFalse, reason: chip.filter.label);
      }
      for (final t in tester.widgetList<Text>(find.byType(Text))) {
        expect(emoji.hasMatch(t.data ?? ''), isFalse, reason: t.data);
      }
      // Every chip draws a Lucide icon.
      expect(
        find.descendant(of: find.byType(InterpretedChip), matching: find.byType(Icon)),
        findsNWidgets(4),
      );
    });

    search('a time phrase becomes a chip and filters', (tester) async {
      await _pump(tester);
      await _type(tester, 'yesterday');
      expect(find.text('Yesterday'), findsWidgets);
      expect(find.byType(SearchResultCard), findsOneWidget);
    });
  });

  group('vibe chips and color swatches (Requirements 3.2 and 4.3)', () {
    Future<void> openFilters(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('Filters'));
      await _settle(tester);
    }

    search('the vibes and colors stay folded behind a Filters button', (tester) async {
      await _pump(tester);
      expect(find.bySemanticsLabel('Filters'), findsOneWidget);
      expect(find.byType(VibeChip), findsNothing);
      expect(find.byType(ColorSwatchChip), findsNothing);

      await tester.tap(
        find.descendant(of: find.byType(SearchField), matching: find.byType(TextField)),
      );
      await _settle(tester);
      expect(find.byType(VibeChip), findsNothing, reason: 'focusing the field is not enough');

      await _type(tester, 'pricing');
      expect(find.byType(SearchResultCard), findsOneWidget);
      expect(find.byType(VibeChip), findsNothing, reason: 'a plain text search stays clean');
      expect(find.byType(ColorSwatchChip), findsNothing);
    });

    search('the Filters button shows ten vibe chips with counts and twelve swatches', (
      tester,
    ) async {
      await _pump(tester);
      await openFilters(tester);
      expect(find.byType(VibeChip), findsNWidgets(10));
      expect(find.byType(ColorSwatchChip), findsNWidgets(12));
      expect(find.bySemanticsLabel('Inspired, 1 memory'), findsOneWidget);
      expect(find.bySemanticsLabel('Stressed, 0 memories'), findsOneWidget);

      await openFilters(tester);
      expect(find.byType(VibeChip), findsNothing, reason: 'a second tap folds them away');
      expect(find.byType(ColorSwatchChip), findsNothing);
    });

    search('a vibe chip filters, and a second tap lifts the filter', (tester) async {
      await _pump(tester);
      await openFilters(tester);
      await tester.tap(find.bySemanticsLabel('Calm, 1 memory'));
      await _settle(tester);
      expect(find.byType(SearchResultCard), findsOneWidget);
      expect(_container(tester).read(searchControllerProvider).vibes, {Vibe.calm});

      await tester.tap(find.bySemanticsLabel('Calm, 1 memory'));
      await _settle(tester);
      expect(find.byType(SearchResultCard), findsNothing);
      expect(find.byType(IndexCard), findsOneWidget);
    });

    search('a picked vibe keeps the rows open even when the button is folded', (tester) async {
      await _pump(tester);
      _container(tester).read(searchControllerProvider.notifier).toggleVibe(Vibe.calm);
      await _settle(tester);
      expect(_container(tester).read(filtersOpenProvider), isFalse);
      expect(find.byType(VibeChip), findsNWidgets(10));
      expect(find.byType(ColorSwatchChip), findsNWidgets(12));
      expect(find.bySemanticsLabel('Filters, 1 picked'), findsOneWidget);
    });

    search('swatches have names for assistive technology', (tester) async {
      await _pump(tester);
      await openFilters(tester);
      for (final name in colorSwatchNames) {
        expect(find.bySemanticsLabel('Color: $name'), findsOneWidget, reason: name);
      }
    });

    search('swatch dots are muted pigments but still search by the lexicon color', (tester) async {
      for (final name in colorSwatchNames) {
        expect(mutedSwatchColor(name), isNotNull, reason: name);
      }
      // No harsh primaries: none of the four named in the polish brief is a dot color.
      final dots = {for (final n in colorSwatchNames) mutedSwatchColor(n)!.toARGB32()};
      expect(dots, hasLength(12));
      for (final raw in [0xFFFF0000, 0xFFFFFF00, 0xFF0000FF, 0xFFFFFFFF]) {
        expect(dots, isNot(contains(raw)));
      }
      // The search keeps matching on the lexicon target, not on the pigment.
      for (final name in colorSwatchNames) {
        final entry = ColorQuery.named(name)!;
        expect(
          ColorQuery.target(name)!.lab,
          Lab.fromRgb((entry.rgb >> 16) & 0xFF, (entry.rgb >> 8) & 0xFF, entry.rgb & 0xFF),
          reason: '$name still targets its lexicon color, not the dot pigment',
        );
      }
    });
  });
  group('the "/" shortcut (focus-safe)', () {
    search('"/" focuses search when focus is not in a text field', (tester) async {
      await _pump(tester);
      final container = _container(tester);
      expect(container.read(searchFocusNodeProvider).hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(searchFocusNodeProvider).hasFocus, isTrue);
    });

    search('"/" typed in the capture field stays in the capture field', (tester) async {
      await _pump(tester);
      final container = _container(tester);
      container.read(captureFocusNodeProvider).requestFocus();
      await tester.pump(const Duration(milliseconds: 100));
      expect(container.read(captureFocusNodeProvider).hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(captureFocusNodeProvider).hasFocus, isTrue);
      expect(container.read(searchFocusNodeProvider).hasFocus, isFalse);
    });

    search('"/" typed in the search field stays there and is not a shortcut', (tester) async {
      await _pump(tester);
      final container = _container(tester);
      container.read(searchFocusNodeProvider).requestFocus();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(searchFocusNodeProvider).hasFocus, isTrue);
    });

    search('Ctrl+K works while typing in a field', (tester) async {
      await _pump(tester);
      _container(tester).read(captureFocusNodeProvider).requestFocus();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SummonPalette), findsOneWidget);
    });
  });

  group('the Summon palette (task 2.5)', () {
    Future<void> openPalette(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> typeInPalette(WidgetTester tester, String text) async {
      await tester.enterText(
        find.descendant(of: find.byType(SummonPalette), matching: find.byType(TextField)),
        text,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 200));
    }

    search('lists sections and quick capture, and no filter toggles until you type', (
      tester,
    ) async {
      await _pump(tester);
      await openPalette(tester);
      expect(find.text('Go to Stream'), findsOneWidget);
      expect(find.text('Quick capture'), findsOneWidget);
      expect(find.textContaining('Toggle vibe'), findsNothing);
    });

    search('typing finds memories and commands together', (tester) async {
      await _pump(tester);
      await openPalette(tester);
      await typeInPalette(tester, 'pricing');
      expect(find.text('Memories'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SummonPalette),
          matching: find.text('Pricing models for the app'),
        ),
        findsOneWidget,
      );
      expect(find.text('Search for "pricing"'), findsOneWidget);
    });

    search('a memory row opens that memory', (tester) async {
      await _pump(tester);
      await openPalette(tester);
      await typeInPalette(tester, 'pricing');
      await tester.tap(
        find.descendant(
          of: find.byType(SummonPalette),
          matching: find.text('Pricing models for the app'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(SummonPalette), findsNothing);
      expect(_container(tester).read(selectedCardIdProvider), 'pricing');
    });

    search('typing "calm" offers the vibe toggle, which applies the filter', (tester) async {
      await _pump(tester);
      await openPalette(tester);
      await typeInPalette(tester, 'toggle vibe: calm');
      await tester.tap(find.text('Toggle vibe: Calm'));
      await _settle(tester);
      expect(_container(tester).read(searchControllerProvider).vibes, {Vibe.calm});
    });

    search('"Search for" hands the query to the stream search', (tester) async {
      await _pump(tester);
      await openPalette(tester);
      await typeInPalette(tester, 'pricing');
      await tester.tap(find.text('Search for "pricing"'));
      await _settle(tester);
      expect(_container(tester).read(searchControllerProvider).query, 'pricing');
      expect(find.byType(SearchResultCard), findsOneWidget);
      final field = tester.widget<TextField>(
        find.descendant(of: find.byType(SearchField), matching: find.byType(TextField)),
      );
      expect(field.controller!.text, 'pricing');
    });
  });

  group('phone', () {
    search('the search opens from the top bar and shows results', (tester) async {
      await _pump(tester, screen: TestScreen.phone);
      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pump(const Duration(milliseconds: 400));
      await _type(tester, 'pricing');
      expect(find.byType(SearchResultCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
