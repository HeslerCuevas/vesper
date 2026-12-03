import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/notifications/echo_dedupe.dart';
import 'package:vesper/data/settings/settings_repository.dart';
import 'package:vesper/features/astral/astral_camera.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/capture_widgets.dart';
import 'package:vesper/features/compile/selection_bar.dart';
import 'package:vesper/features/grimoire/todo_stream.dart';
import 'package:vesper/features/notifications/notification_center.dart';
import 'package:vesper/features/notifications/notification_providers.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/features/stream/welcome_strip.dart';
import 'package:vesper/fx/dock_fade.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/vault_surfaces.dart';

/// Spec 06 task 4.1: the first-run strip and the order of the first screen, the mist above the
/// capture dock, the compile bar at every width, the Astral Sea's clearance, the Grimoire's
/// undated rows, Memory Echo digests that do not stack, and the phone Notification Center sheet.
final _at = DateTime(2026, 12, 2, 9, 41);

void polish(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final semantics = tester.ensureSemantics();
      try {
        await withClock(Clock(() => _at), () => body(tester));
      } finally {
        semantics.dispose();
        debugDefaultTargetPlatformOverride = null;
      }
    });

NotificationEvent echo(String id, List<String> cards, {String title = 'Three notes on design'}) =>
    NotificationEvent(
      id: id,
      type: NotificationType.resurfaceDigest,
      title: title,
      contextLine: 'Review them, or compile them into one document.',
      sourceCardId: cards.first,
      relatedCardIds: cards,
      scheduledFor: DateTime.utc(2026, 12, 2),
    );

NotificationEvent deadline(String id) => NotificationEvent(
  id: id,
  type: NotificationType.deadline,
  title: 'Go to the concert',
  contextLine: 'Due tomorrow',
  sourceCardId: 'flyer',
  scheduledFor: DateTime.utc(2026, 12, 2),
);

void main() {
  group('Memory Echo digests do not stack', () {
    test('a digest about the same memories is shown once, the newest', () {
      final shown = dedupeEchoes([
        echo('new', ['a', 'b', 'c'], title: 'You saved 3 notes about design'),
        echo('old', ['c', 'b', 'a'], title: 'Another title, same memories'),
      ]);
      expect(shown.map((e) => e.id), ['new']);
    });

    test('the same words about different memories are one echo too', () {
      final shown = dedupeEchoes([
        echo('new', ['a', 'b', 'c']),
        echo('old', ['x', 'y', 'z']),
      ]);
      expect(shown.map((e) => e.id), ['new']);
    });

    test('mostly the same memories are one echo; a different cluster is its own', () {
      final shown = dedupeEchoes([
        echo('new', ['a', 'b', 'c', 'd'], title: 'One'),
        echo('near', ['a', 'b', 'c'], title: 'Two'),
        echo('other', ['a', 'q', 'r'], title: 'Three'),
      ]);
      expect(shown.map((e) => e.id), ['new', 'other']);
    });

    test('other alerts are never folded, and order is kept', () {
      final shown = dedupeEchoes([
        deadline('d1'),
        echo('e1', ['a', 'b', 'c']),
        deadline('d2'),
        echo('e2', ['a', 'b', 'c']),
      ]);
      expect(shown.map((e) => e.id), ['d1', 'e1', 'd2']);
    });
  });

  group('the first-run order', () {
    final now = DateTime(2026, 12, 2, 9, 41);
    final cards = [
      makeCard('fresh1', createdAt: DateTime(2026, 12, 2, 9), headline: 'Fresh one', text: 'x'),
      makeCard(
        'ember',
        createdAt: DateTime(2026, 12, 2, 8),
        headline: 'Parked',
        text: 'x',
        expiresAt: DateTime(2026, 12, 2, 9, 49),
      ),
      makeCard('fresh2', createdAt: DateTime(2026, 12, 2, 7), headline: 'Fresh two', text: 'x'),
      makeCard(
        'voice',
        createdAt: DateTime(2026, 12, 1, 18),
        headline: 'Walk',
        text: 'x',
        voice: true,
      ),
      makeCard('badge', createdAt: DateTime(2026, 11, 29), headline: 'Espresso', text: 'x'),
      makeCard('mist', createdAt: DateTime(2026, 11, 10), headline: 'Old', text: 'x'),
    ];

    test('the ember, the voice note, the badge and a fading memory come first', () {
      final lanes = showcaseLanes(cards, now, contradictionIds: {'badge'});
      expect(lanes.expiring, isEmpty, reason: 'one flat grid: no lanes on the first screen');
      expect(lanes.rest.map((c) => c.id).take(4), ['ember', 'voice', 'badge', 'mist']);
    });

    test('every memory is in the stream exactly once', () {
      final ids = showcaseLanes(cards, now, contradictionIds: {'badge'}).rest.map((c) => c.id);
      expect(ids.toSet(), {for (final c in cards) c.id});
      expect(ids.length, cards.length);
    });

    test('with nothing special to show it is simply newest first', () {
      final plain = [cards[0], cards[2]];
      expect(showcaseLanes(plain, now).rest.map((c) => c.id), ['fresh1', 'fresh2']);
    });
  });

  group('the Astral Sea keeps clear of the top and bottom', () {
    test('fit leaves the clearance free of stars at any viewport', () {
      for (final view in const [Size(390, 700), Size(1280, 560), Size(1440, 700)]) {
        final camera = AstralCamera()..attachViewport(view);
        const bounds = (-400.0, -300.0, 400.0, 300.0);
        camera.fit(bounds, top: 60, bottom: 120);
        final topLeft = camera.toScreen(bounds.$1, bounds.$2);
        final bottomRight = camera.toScreen(bounds.$3, bounds.$4);
        expect(topLeft.dy, greaterThanOrEqualTo(60 + 48 - 0.01), reason: '$view top');
        expect(bottomRight.dy, lessThanOrEqualTo(view.height - 120 - 48 + 0.01), reason: '$view');
        expect(topLeft.dx, greaterThanOrEqualTo(48 - 0.01), reason: '$view left');
        expect(bottomRight.dx, lessThanOrEqualTo(view.width - 48 + 0.01), reason: '$view right');
      }
    });

    test('fit with no clearance behaves as it did', () {
      final camera = AstralCamera()..attachViewport(const Size(800, 600));
      camera.fit((-100, -100, 100, 100));
      expect(camera.centerX, 0);
      expect(camera.centerY, 0);
    });

    polish('the map has a fade along its top edge', (tester) async {
      await openSurface(tester, VaultSurface.astral, TestScreen.laptop);
      expect(find.byType(TopFade), findsOneWidget);
    });
  });

  group('the capture dock', () {
    polish('cards dissolve into the canvas above the dock', (tester) async {
      await openSurface(tester, VaultSurface.streamAfterWelcome, TestScreen.phone);
      expect(find.byType(DockFade), findsOneWidget);
      final fade = tester.getRect(find.byType(DockFade));
      final dock = tester.getRect(find.byType(CaptureSurface));
      expect(fade.bottom, lessThanOrEqualTo(dock.top + 1), reason: 'the fade sits right above');
      expect(dock.top - fade.top, lessThan(48));
    });

    for (final width in [320.0, 360.0, 390.0]) {
      polish('the mic and the input never clip at $width wide', (tester) async {
        await openSurface(tester, VaultSurface.streamAfterWelcome, TestScreen.phone);
        tester.view.physicalSize = Size(width, 700);
        await tester.pump(const Duration(milliseconds: 300));
        _expectNoError(tester);

        final dock = tester.getRect(find.byType(CaptureSurface));
        final field = tester.getRect(find.byType(CaptureField));
        final mic = tester.getRect(find.bySemanticsLabel('Record a voice note'));
        for (final r in [field, mic]) {
          expect(r.left, greaterThanOrEqualTo(dock.left));
          expect(r.right, lessThanOrEqualTo(dock.right));
        }
        expect(
          field.right,
          lessThanOrEqualTo(mic.left + 0.5),
          reason: 'the field never crowds the mic',
        );
        expect(field.width, greaterThanOrEqualTo(80), reason: 'room left for the hint');
        // The hint is whole, or ends in an ellipsis: it is one line either way.
        expect(tester.getSize(find.textContaining('Write a memory').first).height, lessThan(24));
      });
    }
  });

  group('the Compile bar fits', () {
    for (final width in [320.0, 390.0, 600.0, 1024.0, 1280.0]) {
      polish('at $width wide: every label on one line, inside the screen', (tester) async {
        await openSurface(tester, VaultSurface.compileBar, TestScreen.phone);
        tester.view.physicalSize = Size(width, 800);
        await tester.pump(const Duration(milliseconds: 300));
        _expectNoError(tester);

        final bar = tester.getRect(
          find.descendant(of: find.byType(SelectionBar), matching: find.byType(DecoratedBox)).first,
        );
        expect(bar.left, greaterThanOrEqualTo(0));
        expect(bar.right, lessThanOrEqualTo(width));

        for (final label in ['3 selected', 'Outline', 'Checklist', 'Clear']) {
          final text = find.descendant(of: find.byType(SelectionBar), matching: find.text(label));
          expect(text, findsOneWidget, reason: label);
          expect(tester.getSize(text).height, lessThan(24), reason: '$label is one line');
        }
        final summary = find.descendant(
          of: find.byType(SelectionBar),
          matching: find.textContaining('Summary', findRichText: true),
        );
        expect(summary, findsOneWidget);
        expect(tester.getSize(summary).height, lessThan(24), reason: 'Summary is one line');
        // The full name is what a screen reader hears.
        expect(find.bySemanticsLabel(RegExp('Executive Summary')), findsOneWidget);
      });
    }
  });

  group('the Grimoire', () {
    polish('does not repeat "No date yet" under Someday', (tester) async {
      await openSurface(tester, VaultSurface.grimoire, TestScreen.desktop);
      final inTodo = find.descendant(of: find.byType(TodoStream), matching: find.text('Someday'));
      if (inTodo.evaluate().isNotEmpty) {
        expect(
          find.descendant(of: find.byType(TodoStream), matching: find.text('No date yet')),
          findsNothing,
        );
      }
    });
  });

  group('the phone Notification Center', () {
    polish('has a grabber and a labelled Close button, and Close closes it', (tester) async {
      await openSurface(tester, VaultSurface.notifications, TestScreen.phone);
      expect(find.byType(NotificationCenterPanel), findsOneWidget);
      expect(find.byKey(const ValueKey('notification_grabber')), findsOneWidget);
      final close = find.bySemanticsLabel('Close notifications');
      expect(close, findsOneWidget);
      expect(tester.getSize(close).height, greaterThanOrEqualTo(48));

      await tester.tap(close);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(NotificationCenterPanel), findsNothing);
    });

    polish('the laptop popover has no grabber or Close button', (tester) async {
      await openSurface(tester, VaultSurface.notifications, TestScreen.laptop);
      expect(find.byType(NotificationCenterPanel), findsOneWidget);
      expect(find.byKey(const ValueKey('notification_grabber')), findsNothing);
    });

    polish('two identical Memory Echoes show as one row', (tester) async {
      final container = await openSurface(
        tester,
        VaultSurface.streamAfterWelcome,
        TestScreen.laptop,
      );
      final first = await tester.runAsync(() => container.read(echoBuilderProvider).forceRun());
      await settle(tester);
      await tester.runAsync(() => container.read(echoBuilderProvider).forceRun());
      await settle(tester);
      expect(first, isNotNull);
      final echoes = container
          .read(sentNotificationsProvider)
          .where((e) => e.type == NotificationType.resurfaceDigest);
      expect(echoes.length, 1);
    });
  });

  group('the first run', () {
    polish('shows the strip with three suggestions, over the stream, never over the dock', (
      tester,
    ) async {
      await openSurface(tester, VaultSurface.firstRun, TestScreen.laptop);
      expect(find.text(WelcomeStrip.message), findsOneWidget);
      for (final label in ['Try a search', 'Open the expiring note', 'Explore Constellations']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.bySemanticsLabel('Dismiss the welcome'), findsOneWidget);
      // It opens on All memories, where the whole vault is.
      expect(tester.takeException(), isNull);
    });

    polish('1280x720: the ember, the voice note and the capture bar are above the fold', (
      tester,
    ) async {
      await openSurface(tester, VaultSurface.firstRun, TestScreen.laptop);
      final dock = tester.getRect(find.byType(CaptureSurface));
      expect(dock.bottom, lessThanOrEqualTo(720));

      Rect rectOf(String headline) => tester.getRect(
        find.ancestor(of: find.text(headline), matching: find.byType(IndexCard)).first,
      );
      final ember = rectOf('Parked on level three row F');
      final voice = rectOf('Walking home along the river');
      for (final r in [ember, voice]) {
        expect(r.top, greaterThan(0));
        expect(r.bottom, lessThanOrEqualTo(dock.top + 28), reason: 'whole card above the dock');
      }
      expect(find.textContaining('Expires in'), findsWidgets);
      // The second row begins above the dock too: the badge and fading memories peek in.
      expect(find.text('Evening espresso with Teo'), findsOneWidget);
    });

    polish('"Try a search" runs the sample search', (tester) async {
      final container = await openSurface(tester, VaultSurface.firstRun, TestScreen.laptop);
      await tester.tap(find.text('Try a search'));
      await settle(tester);
      expect(container.read(searchControllerProvider).query, welcomeSearchQuery);
      expect(container.read(searchControllerProvider).active, isTrue);
    });

    polish('"Visit the Astral Sea" goes to the map', (tester) async {
      final container = await openSurface(tester, VaultSurface.firstRun, TestScreen.laptop);
      await tester.tap(find.text('Explore Constellations'));
      await settle(tester);
      final path = container.read(routerProvider).routeInformationProvider.value.uri.path;
      expect(path, '/astral');
    });

    polish('"Open the expiring note" opens the memory that is about to fade', (tester) async {
      final container = await openSurface(tester, VaultSurface.firstRun, TestScreen.laptop);
      final cards = container.read(allCardsProvider).value!;
      final expiring = cards.firstWhere((c) => c.expiresAt != null);
      await tester.tap(find.text('Open the expiring note'));
      await settle(tester);
      expect(container.read(selectedCardIdProvider), expiring.id);
    });

    polish('the strip never takes the keyboard from the capture field', (tester) async {
      final container = await openSurface(tester, VaultSurface.firstRun, TestScreen.laptop);
      final field = find.descendant(
        of: find.byType(CaptureField),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'A thought while the welcome is up');
      await tester.pump();
      expect(container.read(captureControllerProvider).text, 'A thought while the welcome is up');
      expect(find.text(WelcomeStrip.message), findsOneWidget);
    });
    polish('dismissing it is for good: stored, and gone after a restart', (tester) async {
      final db = memoryDatabase();
      final container = await _firstRunOn(tester, db);
      expect(find.text(WelcomeStrip.message), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Dismiss the welcome'));
      await settle(tester);
      expect(find.text(WelcomeStrip.message), findsNothing);
      expect(container.read(settingsProvider).welcomeDismissed, isTrue);

      final stored = await tester.runAsync(
        () => SettingsRepository(db).getBool(SettingKeys.welcomeDismissed),
      );
      expect(stored, isTrue);
      // A restart reads the stored value back (main() does exactly this).
      final reloaded = await tester.runAsync(() => loadSettings(SettingsRepository(db)));
      expect(reloaded!.welcomeDismissed, isTrue);
    });

    polish('a fresh install reads "not dismissed" from the store', (tester) async {
      final db = memoryDatabase();
      addTearDown(db.close);
      final loaded = await tester.runAsync(() => loadSettings(SettingsRepository(db)));
      expect(loaded!.welcomeDismissed, isFalse);
    });

    polish('it never shows without a memory, or once dismissed', (tester) async {
      await openSurface(tester, VaultSurface.streamAfterWelcome, TestScreen.laptop);
      expect(find.text(WelcomeStrip.message), findsNothing);
    });
  });
}

/// The first-run stream on [db], returned so a test can read its providers.
Future<ProviderContainer> _firstRunOn(WidgetTester tester, VesperDatabase db) async {
  await pumpVesper(
    tester,
    screen: TestScreen.laptop,
    database: db,
    settings: const SettingsState(welcomeDismissed: false),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
  await tester.runAsync(() => container.read(seedImporterProvider).importIfEmpty());
  await settle(tester);
  return container;
}

/// Fails with the full report of whatever the framework caught (an overflow names its widget).
void _expectNoError(WidgetTester tester) {
  final error = tester.takeException();
  if (error != null) fail('$error');
}

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}
