import 'dart:ui' show PointerDeviceKind;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/ambient_clock.dart';
import 'package:vesper/fx/lantern.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);
final _old = _now.subtract(const Duration(days: 20));

List<MemoryCard> _cards() => [
  makeCard(
    'fresh',
    createdAt: DateTime(2025, 11, 19, 20, 12),
    headline: 'Fresh memory',
    text: 'Written this evening.',
  ),
  makeCard(
    'old1',
    createdAt: _old,
    headline: 'Old memory one',
    text: 'Twenty days ago, nearly forgotten.',
  ),
  makeCard(
    'old2',
    createdAt: _old.subtract(const Duration(hours: 1)),
    headline: 'Old memory two',
    text: 'Also twenty days ago.',
  ),
  makeCard(
    'pin',
    createdAt: _old.subtract(const Duration(hours: 2)),
    headline: 'Old but pinned',
    text: 'Pinned cards never decay.',
    pinned: true,
  ),
];

/// flutter_test runs as Android, which would put every card in touch mode, so desktop
/// scenes run as Windows and the touch scenes as Android.
void scene(
  String name,
  Future<void> Function(WidgetTester tester) body, {
  TargetPlatform platform = TargetPlatform.windows,
}) => testWidgets(name, (tester) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await withClock(Clock.fixed(_now), () => body(tester));
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
});

Future<VesperDatabase> _pump(
  WidgetTester tester, {
  TestScreen screen = TestScreen.desktop,
  SettingsState settings = const SettingsState(),
  List<Override> overrides = const [],
  List<MemoryCard>? cards,
}) async {
  final db = memoryDatabase();
  final repo = CardRepository(db, MediaStore(db));
  await tester.runAsync(() => storeAll(repo, cards ?? _cards()));
  await pumpVesper(tester, screen: screen, database: db, settings: settings, overrides: overrides);
  await _settle(tester);
  ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
      .read(streamTabProvider.notifier)
      .select(StreamTab.all);
  await _settle(tester);
  return db;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Finder _title(String text) =>
    find.descendant(of: find.widgetWithText(IndexCard, text), matching: find.text(text));

double _alpha(WidgetTester tester, String title) =>
    tester.widget<Text>(_title(title)).style!.color!.a;

Future<TestGesture> _mouse(WidgetTester tester) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: const Offset(2, 2));
  addTearDown(gesture.removePointer);
  return gesture;
}

void main() {
  group('decay is visual only', () {
    scene('a decayed card fades its text to the role floors, a fresh one does not', (tester) async {
      await _pump(tester);
      expect(_alpha(tester, 'Fresh memory'), closeTo(1.0, 1e-6));
      // Primary text floors at 0.55.
      expect(_alpha(tester, 'Old memory one'), closeTo(0.55, 0.01));
      final excerpt = tester.widget<Text>(
        find.descendant(
          of: find.widgetWithText(IndexCard, 'Old memory one'),
          matching: find.text('Twenty days ago, nearly forgotten.'),
        ),
      );
      // Secondary text floors at 0.85.
      expect(excerpt.style!.color!.a, closeTo(0.85, 0.01));
    });

    scene('a pinned card never decays', (tester) async {
      await _pump(tester);
      expect(_alpha(tester, 'Old but pinned'), closeTo(1.0, 1e-6));
    });

    scene('every text role stays at 4.5:1 or better on a fully misted card', (tester) async {
      await _pump(tester);
      for (final (role, color) in [
        (TextRole.primary, VesperColors.textPrimary),
        (TextRole.secondary, VesperColors.textSecondary),
      ]) {
        final ratio = Decay.renderedContrast(
          textColor: color.toARGB32(),
          role: role,
          surface: VesperColors.surface.toARGB32(),
          prominence: Decay.floorProminence,
        );
        expect(ratio, greaterThanOrEqualTo(4.5), reason: '$role');
      }
    });

    scene('nothing is removed from the stream by decay', (tester) async {
      await _pump(tester);
      expect(find.byType(IndexCard), findsNWidgets(4));
    });
  });

  group('the lantern', () {
    scene('hovering restores full clarity within 120 ms', (tester) async {
      await _pump(tester);
      expect(_alpha(tester, 'Old memory one'), closeTo(0.55, 0.01));
      final mouse = await _mouse(tester);
      await mouse.moveTo(tester.getCenter(find.widgetWithText(IndexCard, 'Old memory one')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(_alpha(tester, 'Old memory one'), closeTo(1.0, 0.01));
      // The neighbour is untouched.
      expect(_alpha(tester, 'Old memory two'), closeTo(0.55, 0.01));
    });

    scene('moving away lets the mist come back', (tester) async {
      await _pump(tester);
      final mouse = await _mouse(tester);
      await mouse.moveTo(tester.getCenter(find.widgetWithText(IndexCard, 'Old memory one')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await mouse.moveTo(const Offset(2, 2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(_alpha(tester, 'Old memory one'), closeTo(0.55, 0.01));
    });

    scene('under reduced motion the restore is instant', (tester) async {
      await _pump(tester, settings: const SettingsState(reducedMotion: true));
      final mouse = await _mouse(tester);
      await mouse.moveTo(tester.getCenter(find.widgetWithText(IndexCard, 'Old memory one')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(_alpha(tester, 'Old memory one'), closeTo(1.0, 0.01));
    });

    scene('the open card is lit', (tester) async {
      await _pump(tester);
      await tester.tap(find.widgetWithText(IndexCard, 'Old memory two'));
      await _settle(tester);
      expect(_alpha(tester, 'Old memory two'), closeTo(1.0, 0.01));
    });

    scene('the controller follows the mouse and ignores touch', (tester) async {
      await _pump(tester);
      final lantern = LanternScope.maybeOf(tester.element(find.byType(IndexCard).first))!;
      final mouse = await _mouse(tester);
      await mouse.moveTo(const Offset(300, 300));
      expect(lantern.pointer, const Offset(300, 300));

      lantern.movePointer(const Offset(5, 5), PointerDeviceKind.touch);
      expect(lantern.pointer, isNull, reason: 'touch has no hover lantern');
      expect(lantern.isTouchMode, isTrue);
    });

    scene('under reduced motion nothing follows the pointer', (tester) async {
      await _pump(tester, settings: const SettingsState(reducedMotion: true));
      final lantern = LanternScope.maybeOf(tester.element(find.byType(IndexCard).first))!;
      final mouse = await _mouse(tester);
      await mouse.moveTo(const Offset(300, 300));
      expect(lantern.pointer, isNull);
    });
  });

  group('touch', () {
    scene(
      platform: TargetPlatform.android,
      'a long press lights the pressed card until the next touch',
      (tester) async {
        await _pump(tester, screen: TestScreen.phone);
        // Pick a decayed card that is on screen and clear of the reading band.
        final center = tester.view.physicalSize.height / 2;
        final target = ['Old memory one', 'Old memory two'].firstWhere((title) {
          final finder = find.widgetWithText(IndexCard, title);
          if (finder.evaluate().isEmpty) return false;
          final rect = tester.getRect(finder);
          return rect.bottom < center - 48 || rect.top > center + 48;
        });
        expect(_alpha(tester, target), closeTo(0.55, 0.01));
        await tester.longPress(find.widgetWithText(IndexCard, target));
        await _settle(tester);
        expect(_alpha(tester, target), closeTo(1.0, 0.01));
      },
    );

    scene(
      platform: TargetPlatform.android,
      'the card in the reading band is lit and the others stay misted',
      (tester) async {
        await _pump(tester, screen: TestScreen.phone);
        final viewportCenter = tester.view.physicalSize.height / 2;

        final lit = <String>[];
        for (final title in ['Old memory one', 'Old memory two', 'Old but pinned']) {
          final finder = find.widgetWithText(IndexCard, title);
          if (finder.evaluate().isEmpty) continue;
          final rect = tester.getRect(finder);
          if (rect.top <= viewportCenter + 24 && rect.bottom >= viewportCenter - 24) {
            lit.add(title);
          }
        }
        expect(lit, isNotEmpty, reason: 'some decayed card sits under the reading band');
        // Whatever sits under the band reads at full clarity.
        for (final title in lit) {
          expect(_alpha(tester, title), closeTo(1.0, 0.01), reason: title);
        }
        // A decayed card that is clear of the band keeps its mist.
        for (final title in ['Old memory one', 'Old memory two']) {
          if (!lit.contains(title) && find.widgetWithText(IndexCard, title).evaluate().isNotEmpty) {
            final rect = tester.getRect(find.widgetWithText(IndexCard, title));
            if (rect.bottom < viewportCenter - 24 || rect.top > viewportCenter + 24) {
              expect(_alpha(tester, title), closeTo(0.55, 0.01), reason: title);
            }
          }
        }
      },
    );
  });

  group('motion', () {
    Future<ShaderCache> shaders(WidgetTester tester) async {
      final cache = ShaderCache();
      addTearDown(cache.dispose);
      await tester.runAsync(() => cache.preload(VesperShaders.mist));
      return cache;
    }

    AmbientClock clockOf(WidgetTester tester) =>
        AmbientClockScope.maybeOf(tester.element(find.byType(IndexCard).first))!;

    scene('misted cards drift on the shared clock', (tester) async {
      final cache = await shaders(tester);
      await _pump(tester, overrides: [shaderCacheProvider.overrideWithValue(cache)]);
      expect(clockOf(tester).isTicking, isTrue);
    });

    scene('reduced motion keeps the mist still: the clock never runs', (tester) async {
      final cache = await shaders(tester);
      await _pump(
        tester,
        settings: const SettingsState(reducedMotion: true),
        overrides: [shaderCacheProvider.overrideWithValue(cache)],
      );
      expect(clockOf(tester).isTicking, isFalse);
      // The static mist is still there: the decayed text is still faded.
      expect(_alpha(tester, 'Old memory one'), closeTo(0.55, 0.01));
    });

    scene('a stream with nothing misted costs no frames', (tester) async {
      final cache = await shaders(tester);
      await _pump(
        tester,
        overrides: [shaderCacheProvider.overrideWithValue(cache)],
        cards: [
          makeCard('a', createdAt: _now, headline: 'Just now', text: 'Fresh.'),
          makeCard(
            'b',
            createdAt: _old,
            headline: 'Pinned and old',
            text: 'Never fades.',
            pinned: true,
          ),
        ],
      );
      expect(clockOf(tester).isTicking, isFalse);
    });
  });
}
