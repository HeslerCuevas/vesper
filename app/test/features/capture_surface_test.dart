import 'dart:ui' show PointerDeviceKind;

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/digest_providers.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/bottom_nav.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/capture_services.dart';
import 'package:vesper/features/capture/capture_widgets.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/capture/evp_waveform.dart';
import 'package:vesper/features/capture/recorder_service.dart';
import 'package:vesper/features/stream/divining_line.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';
import '../support/card_factory.dart';

late FakeRecorder recorder;
late FakeHaptics haptics;
late FakePicker picker;
late FakeBridge bridge;
late HangingStamper stamper;

Future<VesperDatabase> pump(
  WidgetTester tester, {
  TestScreen screen = TestScreen.laptop,
  List<MemoryCard> cards = const [],
}) async {
  recorder = FakeRecorder();
  haptics = FakeHaptics();
  picker = FakePicker();
  bridge = FakeBridge();
  stamper = HangingStamper();
  final db = memoryDatabase();
  if (cards.isNotEmpty) {
    final repo = CardRepository(db, MediaStore(db));
    await tester.runAsync(() => storeAll(repo, cards));
  }
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    overrides: [
      recorderServiceProvider.overrideWithValue(recorder),
      hapticsProvider.overrideWithValue(haptics),
      filePickerServiceProvider.overrideWithValue(picker),
      webInputBridgeProvider.overrideWithValue(bridge),
      contextStamperProvider.overrideWithValue(stamper),
    ],
  );
  await tester.pump(const Duration(milliseconds: 300));
  return db;
}

ProviderContainer container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

Finder get captureField =>
    find.descendant(of: find.byType(CaptureField), matching: find.byType(TextField));

/// Lets real async work (database, fake recorder) finish, then repaints.
Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> mouseClick(WidgetTester tester, Finder target) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.down(tester.getCenter(target));
  await gesture.up();
  await gesture.removePointer();
  await settle(tester);
}

Finder byLabel(String label) => find.bySemanticsLabel(label);

Future<int> cardCount(WidgetTester tester) async =>
    (await tester.runAsync(() => container(tester).read(cardRepositoryProvider).count()))!;

void vesperTest(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(
  name,
  (tester) => withClock(Clock.fixed(DateTime(2026, 11, 24, 17)), () => body(tester)),
);

void main() {
  vesperTest('the desktop bar is attach, field, microphone and Capture, docked to the stream', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byType(CaptureSurface), findsOneWidget);
    expect(byLabel('Attach images or PDFs'), findsOneWidget);
    expect(byLabel('Record a voice note'), findsOneWidget);
    // At 1280x720 the bar is half the pane: the short hint, whole, not the long one cut off.
    expect(find.text('Write a memory'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(CaptureSurface), matching: find.text('Capture')),
      findsOneWidget,
    );
    expect(find.byIcon(VesperIcons.attach), findsOneWidget);
    expect(find.byIcon(VesperIcons.microphone), findsOneWidget);
    // The bar sits at the bottom of the pane, not at the end of the scrolling list.
    final bottom = tester.getBottomLeft(find.byType(CaptureSurface)).dy;
    expect(bottom, greaterThan(720 - 60));
    expect(bridge.attached, isTrue);
    expect(tester.takeException(), isNull);
  });

  group('typing', () {
    vesperTest('Enter sends, and the new card shows Divining... at the top of the stream', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(captureField);
      await tester.enterText(captureField, 'Remember to call Maya');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      await settle(tester);

      expect(await cardCount(tester), 1);
      expect(find.byType(IndexCard), findsOneWidget);
      expect(find.byType(DiviningLine), findsOneWidget);
      expect(find.text('Divining...'), findsOneWidget);
      expect(tester.widget<TextField>(captureField).controller!.text, isEmpty);
      // GR-02: sending put the card on screen and the stamp lookup is still pending.
      expect(stamper.stamped, hasLength(1));
    });

    vesperTest('Shift+Enter does not send', (tester) async {
      await pump(tester);
      await tester.tap(captureField);
      await tester.enterText(captureField, 'Line one');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await settle(tester);
      expect(await cardCount(tester), 0);
      expect(tester.widget<TextField>(captureField).controller!.text, 'Line one');
    });

    vesperTest('the Capture button sends, and is dimmed with nothing to send', (tester) async {
      await pump(tester);
      final button = find.descendant(
        of: find.byType(CaptureSurface),
        matching: find.text('Capture'),
      );
      await tester.tap(button);
      await settle(tester);
      expect(await cardCount(tester), 0, reason: 'an empty draft sends nothing');

      await tester.enterText(captureField, 'A thought');
      await tester.pump();
      await tester.tap(button);
      await settle(tester);
      expect(await cardCount(tester), 1);
    });
  });

  group('attachments', () {
    vesperTest('the picker attaches a chip, remove takes it away', (tester) async {
      await pump(tester);
      picker.files = [PickedFile(name: 'floorplan.png', bytes: Uint8List(8), mime: 'image/png')];
      await tester.tap(byLabel('Attach images or PDFs'));
      await settle(tester);
      expect(find.text('floorplan.png'), findsOneWidget);
      expect(find.byIcon(VesperIcons.image), findsOneWidget);

      await tester.tap(byLabel('Remove floorplan.png'));
      await settle(tester);
      expect(find.text('floorplan.png'), findsNothing);
    });

    vesperTest('pasted and dropped files arrive through the web bridge', (tester) async {
      await pump(tester);
      bridge.onFiles!([PickedFile(name: 'Pasted image', bytes: Uint8List(8), mime: 'image/png')]);
      await settle(tester);
      expect(find.text('Pasted image'), findsOneWidget);

      bridge.isDragging = true;
      await tester.pump();
      expect(find.text('Drop images or PDFs to attach them'), findsOneWidget);
      bridge.isDragging = false;
      await tester.pump();
      expect(find.text('Drop images or PDFs to attach them'), findsNothing);
    });

    vesperTest('text, an image and a voice note send as one combo card', (tester) async {
      await pump(tester);
      await tester.enterText(captureField, 'The venue we liked');
      bridge.onFiles!([PickedFile(name: 'v.png', bytes: Uint8List(8), mime: 'image/png')]);
      await settle(tester);
      recorder.result = RecordedAudio(
        bytes: Uint8List.fromList([1, 2, 3]),
        mime: 'audio/webm;codecs=opus',
        durationSec: 5,
      );
      await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      await settle(tester);
      expect(await cardCount(tester), 1);

      final card = (await tester.runAsync(() async {
        final cards = await container(tester).read(cardRepositoryProvider).watchAll().first;
        return cards.single;
      }))!;
      expect(card.rawInputs.map((r) => r.kind), [Modality.text, Modality.image, Modality.audio]);
      expect(card.rawInputs.last.mime, 'audio/webm');
    });
  });

  group('voice', () {
    vesperTest('a mouse click starts recording and a second click sends it', (tester) async {
      await pump(tester);
      recorder.result = RecordedAudio(
        bytes: Uint8List.fromList([1, 2, 3]),
        mime: 'audio/webm',
        durationSec: 3,
      );
      await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      expect(container(tester).read(captureControllerProvider).phase, RecordingPhase.toggled);
      expect(find.byType(RecordingStrip), findsOneWidget);
      expect(find.byType(EvpWaveform), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
      expect(byLabel('Stop recording and capture'), findsOneWidget);

      recorder.amps.add(0.8);
      await settle(tester);
      await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      expect(container(tester).read(captureControllerProvider).phase, RecordingPhase.idle);
      expect(await cardCount(tester), 1);
      expect(find.byType(RecordingStrip), findsNothing);
    });

    testWidgets('the recording strip counts the elapsed time live, as MM:SS', (tester) async {
      var now = DateTime.utc(2026, 12, 2, 9);
      final semantics = tester.ensureSemantics();
      await withClock(Clock(() => now), () async {
        await pump(tester);
        recorder.result = RecordedAudio(
          bytes: Uint8List.fromList([1, 2, 3]),
          mime: 'audio/webm',
          durationSec: 65,
        );
        await mouseClick(tester, find.byIcon(VesperIcons.microphone));
        expect(find.byKey(const ValueKey('recording_timer')), findsOneWidget);
        expect(find.text('00:00'), findsOneWidget);

        now = now.add(const Duration(seconds: 7, milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('00:07'), findsOneWidget, reason: 'seconds, never rounded up');

        now = now.add(const Duration(seconds: 58));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('01:05'), findsOneWidget, reason: 'minutes roll over, two digits each');
        expect(find.bySemanticsLabel(RegExp('Recording, 01:05')), findsOneWidget);

        await mouseClick(tester, find.byIcon(VesperIcons.microphone));
        expect(find.byType(RecordingStrip), findsNothing);
        expect(RecordingStrip.clock(const Duration(minutes: 10)), '10:00');
        expect(RecordingStrip.clock(Duration.zero), '00:00');
      });
      semantics.dispose();
    });

    testWidgets('a recording redraws only its strip, not the whole capture surface', (
      tester,
    ) async {
      var now = DateTime.utc(2026, 12, 2, 9);
      await withClock(Clock(() => now), () async {
        await pump(tester);
        recorder.result = RecordedAudio(
          bytes: Uint8List.fromList([1, 2, 3]),
          mime: 'audio/webm',
          durationSec: 3,
        );
        await mouseClick(tester, find.byIcon(VesperIcons.microphone));
        expect(find.byType(RecordingStrip), findsOneWidget);

        var surface = 0;
        var strip = 0;
        debugOnRebuildDirtyWidget = (element, builtOnce) {
          if (element.widget is CaptureSurface) surface++;
          if (element.widget is RecordingStrip) strip++;
        };
        addTearDown(() => debugOnRebuildDirtyWidget = null);
        // Three seconds of recording: the clock ticks ten times a second, the waveform twenty.
        for (var i = 0; i < 30; i++) {
          now = now.add(const Duration(milliseconds: 100));
          recorder.amps.add(0.2 + (i % 5) / 10);
          recorder.amps.add(0.3 + (i % 3) / 10);
          await tester.pump(const Duration(milliseconds: 100));
        }
        debugOnRebuildDirtyWidget = null;

        expect(find.text('00:03'), findsOneWidget);
        expect(surface, 0, reason: 'ticks and amplitudes never rebuild the surface itself');
        // The strip follows the seconds (about three) and nothing else.
        expect(strip, lessThanOrEqualTo(6));
        await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      });
    });

    vesperTest('the Brain Dump toggle records with a timer and waveform, and one tap ends it', (
      tester,
    ) async {
      await pump(tester);
      recorder.result = RecordedAudio(
        bytes: Uint8List.fromList([1, 2, 3]),
        mime: 'audio/webm',
        durationSec: 95,
      );
      expect(byLabel('Start a Brain Dump, up to 10 minutes'), findsOneWidget);

      await mouseClick(tester, find.byIcon(VesperIcons.brainDump));
      expect(container(tester).read(captureControllerProvider).phase, RecordingPhase.brainDump);
      expect(find.byType(RecordingStrip), findsOneWidget);
      expect(find.byType(EvpWaveform), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
      expect(find.text(brainDumpHint), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Brain Dump, 00:00 of 10:00')), findsOneWidget);
      expect(byLabel('Stop the Brain Dump and capture'), findsOneWidget);

      await mouseClick(tester, find.byIcon(VesperIcons.brainDump).last);
      expect(container(tester).read(captureControllerProvider).phase, RecordingPhase.idle);
      expect(await cardCount(tester), 1);
      expect(find.byType(RecordingStrip), findsNothing);
      final isBrainDump = (await tester.runAsync(() async {
        final cards = await container(tester).read(cardRepositoryProvider).watchAll().first;
        return container(tester).read(outboxRepositoryProvider).isBrainDump(cards.single.id);
      }))!;
      expect(isBrainDump, isTrue);
    });

    vesperTest('a plain voice note is not a Brain Dump, and the toggle waits while it records', (
      tester,
    ) async {
      await pump(tester);
      recorder.result = RecordedAudio(
        bytes: Uint8List.fromList([4, 5, 6]),
        mime: 'audio/webm',
        durationSec: 4,
      );
      await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      // Mid-recording the Brain Dump control is inert: no second recording starts.
      await mouseClick(tester, find.byIcon(VesperIcons.brainDump));
      expect(container(tester).read(captureControllerProvider).phase, RecordingPhase.toggled);

      await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      final isBrainDump = (await tester.runAsync(() async {
        final cards = await container(tester).read(cardRepositoryProvider).watchAll().first;
        return container(tester).read(outboxRepositoryProvider).isBrainDump(cards.single.id);
      }))!;
      expect(isBrainDump, isFalse);
    });
    vesperTest('a touch tap only shows the hold hint', (tester) async {
      await pump(tester);
      await tester.tap(find.byIcon(VesperIcons.microphone));
      await settle(tester);
      expect(find.text('Press and hold the microphone to record.'), findsOneWidget);
      expect(recorder.started, isFalse);
    });

    vesperTest('press and hold records and release sends', (tester) async {
      await pump(tester);
      recorder.result = RecordedAudio(
        bytes: Uint8List.fromList([1, 2, 3]),
        mime: 'audio/mp4',
        durationSec: 2,
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(VesperIcons.microphone)),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await settle(tester);
      expect(container(tester).read(captureControllerProvider).phase, RecordingPhase.holding);
      expect(find.text('Release to send. Slide away to cancel.'), findsOneWidget);

      await gesture.up();
      await settle(tester);
      expect(await cardCount(tester), 1);
      expect(haptics.events, ['start', 'sent']);
    });

    vesperTest('sliding more than 80 dp away and releasing cancels', (tester) async {
      await pump(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(VesperIcons.microphone)),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await settle(tester);
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump();
      expect(find.text('Release to cancel.'), findsOneWidget);

      await gesture.up();
      await settle(tester);
      expect(await cardCount(tester), 0);
      expect(recorder.cancelled, isTrue);
      expect(haptics.events, ['start', 'cancelled']);
    });

    vesperTest('a denied microphone shows one inline line and typing still works', (tester) async {
      await pump(tester);
      recorder.permission = false;
      await mouseClick(tester, find.byIcon(VesperIcons.microphone));
      expect(
        find.text('The microphone is off. You can still type or attach files.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Dialog), findsNothing);

      await tester.enterText(captureField, 'Typed instead');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      await settle(tester);
      expect(await cardCount(tester), 1);
    });
  });

  group('phone dock', () {
    vesperTest('fits 390 wide with an icon-only Capture button and no overflow', (tester) async {
      await pump(tester, screen: TestScreen.phone);
      final dock = find.byType(CaptureSurface);
      expect(tester.widget<CaptureSurface>(dock).dock, isTrue);
      expect(tester.getSize(dock).width, closeTo(390 - 24, 1));
      expect(
        find.descendant(of: dock, matching: find.text('Capture')),
        findsNothing,
        reason: 'the dock send button is an icon with a Capture label for assistive tech',
      );
      expect(byLabel('Capture'), findsWidgets);
      expect(tester.takeException(), isNull);
      // Touch targets are at least 44 dp.
      expect(
        tester.getSize(find.bySemanticsLabel('Record a voice note')).height,
        greaterThanOrEqualTo(44),
      );
    });

    vesperTest('rises above the software keyboard, and the bottom bar steps aside', (tester) async {
      await pump(tester, screen: TestScreen.phone);
      expect(find.byType(VesperBottomNav), findsOneWidget);
      final restingBottom = tester.getBottomLeft(find.byType(CaptureSurface)).dy;

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VesperBottomNav), findsNothing);
      final bottom = tester.getBottomLeft(find.byType(CaptureSurface)).dy;
      expect(bottom, lessThanOrEqualTo(844 - 300));
      expect(bottom, lessThan(restingBottom));
      expect(tester.takeException(), isNull);
    });
  });
}
