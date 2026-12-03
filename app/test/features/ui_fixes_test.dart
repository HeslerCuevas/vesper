import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/sections.dart';
import 'package:vesper/app/shell/bottom_nav.dart';
import 'package:vesper/app/shell/sidebar.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/features/actions/action_controls.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/recorder_service.dart';
import 'package:vesper/features/grimoire/grimoire_screen.dart';
import 'package:vesper/features/inspection/inspection_widgets.dart';
import 'package:vesper/features/settings/settings_action_row.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/welcome_strip.dart';
import 'package:vesper/theme/quiet_button.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper/theme/vesper_typography.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';
import '../support/vault_surfaces.dart';

/// Layout fixes of the polish round: memory headings and actions, the welcome strip, Settings,
/// the Dossier detail and the recorder's error snackbar.

final _now = DateTime(2025, 11, 19, 21, 30);

void ui(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await withClock(Clock.fixed(_now), () => body(tester));
    });

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell, skipOffstage: false)));

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

class _FailingRecorder extends FakeRecorder {
  @override
  Future<void> start() async => throw const RecorderException('The recorder is broken.');
}

void main() {
  group('navigation names', () {
    ui('the bottom bar says Stream, Calendar, Stars and People on one line each', (tester) async {
      await pumpVesper(tester, screen: TestScreen.phone, textScale: 1.3);
      // The narrowest phone, with the largest text size the app supports.
      tester.view.physicalSize = const Size(320, 640);
      await tester.pump(const Duration(milliseconds: 300));
      for (final label in ['Stream', 'Calendar', 'Stars', 'People']) {
        final text = find.descendant(of: find.byType(VesperBottomNav), matching: find.text(label));
        expect(text, findsOneWidget, reason: label);
        final widget = tester.widget<Text>(text);
        expect(widget.maxLines, 1, reason: label);
        expect(widget.overflow, TextOverflow.ellipsis, reason: label);
        expect(widget.softWrap, isFalse, reason: label);
        // One line: its height is one line of the caption.
        expect(tester.getSize(text).height, lessThan(24), reason: label);
      }
      for (final old in ['Grimoire', 'Astral Sea', 'Dossiers']) {
        expect(find.text(old), findsNothing, reason: old);
      }
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });

    ui('the sidebar uses the same names on a desktop', (tester) async {
      await pumpVesper(tester);
      for (final label in ['Stream', 'Calendar', 'Stars', 'People', 'Settings']) {
        expect(
          find.descendant(of: find.byType(VesperSidebar), matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(find.text('Astral Sea'), findsNothing);
    });

    ui('the routes and shortcuts keep their paths', (tester) async {
      expect(VesperSections.grimoire.path, '/grimoire');
      expect(VesperSections.astralSea.path, '/astral');
      expect(VesperSections.dossiers.path, '/dossiers');
      expect(VesperSections.astralSea.label, 'Stars');
      expect(VesperSections.astralSea.heading, 'Constellations');
      expect(VesperSections.grimoire.heading, 'Calendar');
      expect(VesperSections.dossiers.heading, 'People');
    });

    ui('Calendar has its own header and a quiet line', (tester) async {
      await openSurface(tester, VaultSurface.grimoire, TestScreen.desktop);
      expect(
        find.descendant(of: find.byType(GrimoireScreen), matching: find.text('Calendar')),
        findsOneWidget,
      );
      expect(find.text('Your memories, bound by day.'), findsOneWidget);
      expect(find.text('Grimoire'), findsNothing);
    });

    ui('People has its own header and a quiet line', (tester) async {
      await openSurface(tester, VaultSurface.dossiers, TestScreen.desktop);
      expect(find.text('Everyone your memories remember.'), findsOneWidget);
      expect(find.text('Dossiers'), findsNothing);
      expect(find.textContaining('ossier'), findsNothing);
    });

    ui('the map screen says Constellations while the nav says Stars', (tester) async {
      await openSurface(tester, VaultSurface.astral, TestScreen.phone);
      expect(find.text('Constellations'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(VesperBottomNav), matching: find.text('Stars')),
        findsOneWidget,
      );
      expect(find.text('Astral Sea'), findsNothing);
    });
  });

  group('a memory in full', () {
    Future<void> openFirstCard(WidgetTester tester, TestScreen screen) async {
      final container = await openSurface(tester, VaultSurface.streamAfterWelcome, screen);
      final id = container.read(allCardsProvider).value!.first.id;
      container.read(routerProvider).go('/card/$id');
      await _settle(tester);
    }

    ui('section titles are 16 dp bold serif in parchment with a terracotta mark', (tester) async {
      await openFirstCard(tester, TestScreen.phone);
      for (final title in ['As you kept it', 'As Vesper read it', 'Connected memories']) {
        final text = tester.widget<Text>(find.text(title));
        expect(text.style!.fontFamily, VesperTypography.serif, reason: title);
        expect(text.style!.fontSize, 16, reason: title);
        expect(text.style!.fontWeight, FontWeight.w700, reason: title);
        expect(text.style!.color, VesperColors.parchment, reason: title);
      }
      expect(find.text('Contradiction alerts'), findsOneWidget);
      expect(find.text('People'), findsOneWidget);
      expect(find.textContaining('From '), findsWidgets);
      // 20 dp above, and a terracotta rule beside the words.
      final heading = find.ancestor(
        of: find.text('As you kept it'),
        matching: find.byType(InspectionHeading),
      );
      final padding = tester.widget<Padding>(
        find.descendant(of: heading, matching: find.byType(Padding)).first,
      );
      expect((padding.padding as EdgeInsets).top, 20);
      final rule = find.descendant(
        of: heading,
        matching: find.byWidgetPredicate(
          (w) => w is DecoratedBox && (w.decoration as BoxDecoration).color == VesperColors.accent,
        ),
      );
      expect(rule, findsOneWidget);
    });

    ui('on a phone Edit, Pin, expiry and Select thread are a 2x2 grid of equal buttons', (
      tester,
    ) async {
      await openFirstCard(tester, TestScreen.phone);
      final grid = find.byKey(const ValueKey('detail_actions_grid'));
      expect(grid, findsOneWidget);
      final buttons = [
        ...tester.widgetList<QuietButton>(
          find.descendant(of: grid, matching: find.byType(QuietButton)),
        ),
      ];
      expect(buttons.map((b) => b.label), containsAll(['Edit', 'Select thread']));
      expect(find.descendant(of: grid, matching: find.byType(ActionControlButton)), findsOneWidget);

      Rect rectOf(Finder f) => tester.getRect(f);
      final edit = rectOf(
        find.descendant(of: grid, matching: find.widgetWithText(QuietButton, 'Edit')),
      );
      final thread = rectOf(
        find.descendant(of: grid, matching: find.widgetWithText(QuietButton, 'Select thread')),
      );
      final pin = rectOf(
        find.descendant(
          of: grid,
          matching: find.byWidgetPredicate(
            (w) => w is QuietButton && (w.label == 'Pin' || w.label == 'Unpin'),
          ),
        ),
      );
      final expiry = rectOf(find.descendant(of: grid, matching: find.byType(ActionControlButton)));
      // Two columns, equal widths and heights.
      expect(edit.width, closeTo(pin.width, 0.5));
      expect(expiry.width, closeTo(thread.width, 0.5));
      expect(edit.width, closeTo(thread.width, 0.5));
      expect(edit.height, closeTo(expiry.height, 0.5));
      // 10 dp between them both ways, and the rows line up.
      expect(pin.left - edit.right, closeTo(10, 0.5));
      expect(thread.left - expiry.right, closeTo(10, 0.5));
      expect(expiry.top - edit.bottom, closeTo(10, 0.5));
      expect(edit.left, closeTo(expiry.left, 0.5));
      expect(pin.left, closeTo(thread.left, 0.5));
    });

    ui('on a desktop the actions stay in one wrapping row', (tester) async {
      final container = await openSurface(
        tester,
        VaultSurface.streamAfterWelcome,
        TestScreen.desktop,
      );
      container
          .read(selectedCardIdProvider.notifier)
          .select(container.read(allCardsProvider).value!.first.id);
      await _settle(tester);
      expect(find.byKey(const ValueKey('detail_actions_grid')), findsNothing);
    });
  });

  group('the welcome strip', () {
    ui('two equal buttons in one centred row, 12 dp apart', (tester) async {
      await openSurface(tester, VaultSurface.firstRun, TestScreen.phone);
      expect(find.text(WelcomeStrip.message), findsOneWidget);
      expect(WelcomeStrip.message, isNot(contains('\u2014')));
      final search = tester.getRect(find.widgetWithText(QuietButton, 'Try a search'));
      final sea = tester.getRect(find.widgetWithText(QuietButton, 'Explore Constellations'));
      expect(search.width, closeTo(sea.width, 0.5));
      expect(search.top, closeTo(sea.top, 0.5));
      expect(sea.left - search.right, closeTo(WelcomeStrip.buttonGap, 0.5));
      // Centred in the strip: the same space on both sides.
      final strip = tester.getRect(find.byType(WelcomeStrip));
      expect(search.left - strip.left, closeTo(strip.right - sea.right, 20));
    });
  });

  group('Settings', () {
    ui('every action button is 120 by 40', (tester) async {
      await openSurface(tester, VaultSurface.settings, TestScreen.laptop);
      for (final title in ['Reset Guest Vault', 'Export vault', 'Import insights']) {
        expect(find.text(title), findsOneWidget);
      }
      final rows = find.byType(SettingsActionRow);
      expect(rows, findsNWidgets(7), reason: 'reset, export, import and the four demo controls');
      for (final button in tester.widgetList<QuietButton>(
        find.descendant(of: rows, matching: find.byType(QuietButton)),
      )) {
        final size = tester.getSize(find.descendant(of: rows, matching: find.byWidget(button)));
        expect(size, const Size(120, 40), reason: button.label);
      }
      for (final label in ['Reset', 'Export', 'Choose file']) {
        expect(find.widgetWithText(QuietButton, label), findsOneWidget);
      }
    });

    ui('the demo controls use the same rows as the settings above them', (tester) async {
      await openSurface(tester, VaultSurface.settings, TestScreen.phone);
      for (final title in [
        'Send a memory-attached notification now',
        'Create a note that expires in 60 seconds',
        'Run Serendipity Shuffle',
        'Trigger Memory Echo',
      ]) {
        await tester.ensureVisible(find.text(title));
        final row = find.ancestor(of: find.text(title), matching: find.byType(SettingsActionRow));
        expect(row, findsOneWidget, reason: title);
        final button = tester.getRect(find.descendant(of: row, matching: find.byType(QuietButton)));
        final text = tester.getRect(find.text(title));
        expect(button.left, greaterThan(text.left), reason: 'the button is on the right');
        expect(button.size, const Size(120, 40));
      }
      expect(find.byType(Divider), findsWidgets);
    });

    ui('from 960 dp there are two columns, 28 dp apart, at most 1120 wide', (tester) async {
      await openSurface(tester, VaultSurface.settings, TestScreen.desktop);
      final row = find.byKey(const ValueKey('settings_two_columns'));
      expect(row, findsOneWidget);
      expect(tester.getSize(row).width, lessThanOrEqualTo(1120));
      final left = tester.getRect(find.text('Sound'));
      final right = tester.getRect(find.text('Séance Demo Controls'));
      expect(right.left, greaterThan(left.right));
      // Preferences on the left, the demo controls on the right, tops aligned.
      expect(tester.getRect(find.text('Reset Guest Vault')).left, lessThan(right.left));
      final columnWidth = (tester.getSize(row).width - 28) / 2;
      expect(
        tester.getRect(find.text('Reset Guest Vault')).left,
        closeTo(tester.getRect(row).left, 1),
      );
      expect(right.left, closeTo(tester.getRect(row).left + columnWidth + 28, 1));
    });

    ui('narrower than 960 dp it stays one column', (tester) async {
      await openSurface(tester, VaultSurface.settings, TestScreen.phone);
      expect(find.byKey(const ValueKey('settings_two_columns')), findsNothing);
    });
  });

  group('a person', () {
    Future<void> openDossier(WidgetTester tester, TestScreen screen) async {
      final container = await openSurface(tester, VaultSurface.dossiers, screen);
      final id = container
          .read(routerProvider)
          .state
          .uri
          .path; // the list, to learn nothing: the id comes from the seeded vault
      expect(id, '/dossiers');
      container.read(routerProvider).go('/dossiers/dossier_marisol');
      await _settle(tester);
    }

    ui('every memory card is the same width on a desktop', (tester) async {
      await openDossier(tester, TestScreen.desktop);
      final cards = find.descendant(
        of: find.byKey(const ValueKey('dossier_memories')),
        matching: find.byType(IndexCard),
      );
      expect(cards, findsAtLeastNWidgets(2));
      final widths = [
        for (var i = 0; i < tester.widgetList(cards).length; i++) tester.getSize(cards.at(i)).width,
      ];
      for (final w in widths) {
        expect(w, closeTo(widths.first, 0.5));
      }
    });

    ui('on a phone the last memory scrolls clear of the bottom bar', (tester) async {
      await openDossier(tester, TestScreen.phone);
      await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -6000));
      await _settle(tester);
      final cards = find.descendant(
        of: find.byKey(const ValueKey('dossier_memories')),
        matching: find.byType(IndexCard),
      );
      final last = tester.getRect(cards.at(tester.widgetList(cards).length - 1));
      // The bar is 56 dp tall, and 32 dp more is kept clear above it.
      expect(last.bottom, lessThanOrEqualTo(TestScreen.phone.size.height - 56 - 32 + 0.5));
    });
  });

  group('the microphone', () {
    Future<ProviderContainer> pump(WidgetTester tester, FakeRecorder recorder) async {
      await pumpVesper(
        tester,
        screen: TestScreen.phone,
        overrides: [recorderServiceProvider.overrideWithValue(recorder)],
      );
      return _container(tester);
    }

    ui('a denied microphone says so in a snackbar, and typing still works', (tester) async {
      final container = await pump(tester, FakeRecorder()..permission = false);
      await container.read(captureControllerProvider.notifier).startRecording();
      await _settle(tester);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('microphone access'), findsOneWidget);
      expect(container.read(captureControllerProvider).recording, isFalse);
      expect(container.read(captureControllerProvider).alert, isNull, reason: 'shown once');
    });

    ui('a recorder that cannot start is explained, not swallowed', (tester) async {
      final container = await pump(tester, _FailingRecorder());
      await container.read(captureControllerProvider.notifier).startRecording();
      await _settle(tester);
      expect(find.text('The recorder is broken.'), findsOneWidget);
    });
  });
}
