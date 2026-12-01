import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/sound_toggle.dart';
import 'package:vesper/data/settings/settings_repository.dart';
import 'package:vesper/features/inspection/inspection_actions.dart';
import 'package:vesper/features/stream/digestion_watcher.dart';
import 'package:vesper/fx/ash_stage.dart';
import 'package:vesper/services/sound/sound_engine.dart';
import 'package:vesper/services/sound/sound_engine_mobile.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/fake_sound_engine.dart';

/// Spec 06, task 2.2 and 2.3: muted by default, unlocked by the first gesture, switched by the
/// header toggle, and played by the three triggers.
void main() {
  ProviderContainer containerWith(FakeSoundEngine engine, {bool audioOn = false}) {
    final db = memoryDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(SettingsState(audioOn: audioOn)),
        soundEngineFactoryProvider.overrideWithValue(() => engine),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('the engine follows the Sound setting', () {
    test('it starts muted and the first read does not touch the platform beyond building it', () {
      final engine = FakeSoundEngine();
      final container = containerWith(engine);
      expect(container.read(soundEngineProvider), same(engine));
      expect(engine.muted, isTrue);
      expect(engine.unlockCalls, 0);
    });

    test('a persisted "on" starts unmuted, and the setting mutes and unmutes it live', () async {
      final engine = FakeSoundEngine();
      final container = containerWith(engine, audioOn: true);
      container.read(soundEngineProvider);
      expect(engine.muted, isFalse);

      await container.read(settingsProvider.notifier).setAudioOn(value: false);
      expect(engine.muted, isTrue);
      await container.read(settingsProvider.notifier).setAudioOn(value: true);
      expect(engine.muted, isFalse);
    });

    test('a muted engine plays nothing, even when asked', () async {
      final engine = FakeSoundEngine();
      final container = containerWith(engine);
      final sounds = container.read(soundEngineProvider);
      await sounds.unlock();
      sounds.play(Sfx.chime);
      expect(engine.heard, isEmpty);
    });

    test('disposing the container disposes the engine', () {
      final engine = FakeSoundEngine();
      final container = containerWith(engine);
      container.read(soundEngineProvider);
      container.dispose();
      expect(engine.disposed, isTrue);
    });
  });

  group('the three triggers', () {
    test(
      'the whisper, the chime and the crackle each play their own sound when sound is on',
      () async {
        final engine = FakeSoundEngine();
        final container = containerWith(engine, audioOn: true);
        await container.read(soundEngineProvider).unlock();

        container.read(whisperSoundProvider)();
        container.read(indexedHookProvider)(makeCard('a', createdAt: DateTime(2026, 11, 24, 12)));
        container.read(dissolveStartHookProvider)();

        expect(engine.heard, [Sfx.whisper, Sfx.chime, Sfx.crackle]);
      },
    );

    test('with sound off none of them plays', () async {
      final engine = FakeSoundEngine();
      final container = containerWith(engine);
      await container.read(soundEngineProvider).unlock();

      container.read(whisperSoundProvider)();
      container.read(indexedHookProvider)(makeCard('a', createdAt: DateTime(2026, 11, 24, 12)));
      container.read(dissolveStartHookProvider)();

      expect(engine.heard, isEmpty);
    });

    test('the chime waits for the Sound setting at the moment it fires', () async {
      final engine = FakeSoundEngine();
      final container = containerWith(engine);
      await container.read(soundEngineProvider).unlock();
      final card = makeCard('a', createdAt: DateTime(2026, 11, 24, 12));

      container.read(indexedHookProvider)(card);
      await container.read(settingsProvider.notifier).setAudioOn(value: true);
      container.read(indexedHookProvider)(card);

      expect(engine.heard, [Sfx.chime]);
    });
  });

  group('the header toggle and the first gesture', () {
    late FakeSoundEngine engine;

    Future<void> pump(WidgetTester tester, {TestScreen screen = TestScreen.desktop}) async {
      engine = FakeSoundEngine();
      await pumpVesper(tester, screen: screen, sound: engine);
    }

    testWidgets('1440x900: a quiet toggle, muted at first, unmutes on a press and persists', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byType(SoundToggle), findsOneWidget);
      expect(find.bySemanticsLabel('Unmute sounds'), findsOneWidget);

      await tester.tap(find.byType(SoundToggle));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.bySemanticsLabel('Mute sounds'), findsOneWidget);
      expect(engine.unlockCalls, greaterThan(0), reason: 'the press is the gesture that unlocks');
      expect(engine.muted, isFalse);

      final db = ProviderScope.containerOf(tester.element(find.byType(SoundToggle)));
      final repo = db.read(settingsRepositoryProvider);
      expect(await tester.runAsync(() => repo.getBool(SettingKeys.audioOn)), isTrue);

      await tester.tap(find.byType(SoundToggle));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.bySemanticsLabel('Unmute sounds'), findsOneWidget);
      expect(engine.muted, isTrue);
    });

    testWidgets('390x844 and 1280x720: the toggle is in the header at every size', (tester) async {
      for (final screen in [TestScreen.phone, TestScreen.laptop]) {
        await pump(tester, screen: screen);
        expect(find.byType(SoundToggle), findsOneWidget, reason: screen.label);
        final box = tester.getRect(find.byType(SoundToggle));
        expect(box.width, greaterThanOrEqualTo(40), reason: 'tap target on ${screen.label}');
        expect(box.height, greaterThanOrEqualTo(40));
        expect(box.top, lessThan(120), reason: 'in the header on ${screen.label}');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('the first pointer release unlocks audio, and later ones do not repeat it', (
      tester,
    ) async {
      await pump(tester);
      expect(engine.unlockCalls, 0, reason: 'nothing is unlocked before a gesture');

      await tester.tapAt(const Offset(700, 450));
      await tester.pump(const Duration(milliseconds: 50));
      expect(engine.unlockCalls, 1);
      expect(engine.unlocked, isTrue);

      await tester.tapAt(const Offset(700, 450));
      await tester.pump(const Duration(milliseconds: 50));
      expect(engine.unlockCalls, 1);
    });

    testWidgets('a key press unlocks audio too, without being consumed', (tester) async {
      await pump(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump(const Duration(milliseconds: 50));
      expect(engine.unlockCalls, 1);
    });

    testWidgets('a browser that refuses the first gesture is asked again on the next', (
      tester,
    ) async {
      engine = FakeSoundEngine(unlockSucceeds: false);
      await pumpVesper(tester, sound: engine);
      for (var i = 0; i < 3; i++) {
        await tester.tapAt(const Offset(700, 450), kind: PointerDeviceKind.mouse);
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(engine.unlockCalls, 3);
      expect(engine.unlocked, isFalse);
    });
  });

  group('headless safety', () {
    test('the mobile engine is silent and never throws without an audio plugin', () async {
      final engine = MobileSoundEngine();
      expect(engine.muted, isTrue);
      expect(engine.unlocked, isFalse);

      // Muted: it builds nothing and touches no plugin.
      await engine.unlock();
      engine.play(Sfx.chime);
      expect(engine.unlocked, isFalse);

      // Unmuted on the Dart VM there is no audio plugin: it fails quietly and stays locked.
      final errors = <Object>[];
      await runZonedGuarded(() async {
        engine.muted = false;
        await engine.unlock();
        engine.play(Sfx.whisper);
        engine.play(Sfx.crackle);
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }, (error, _) => errors.add(error));
      expect(errors, isEmpty);
      expect(engine.unlocked, isFalse);
      await engine.dispose();
    });

    test('every sound has PCM ready, and the bank renders each only once', () {
      for (final sfx in Sfx.values) {
        expect(SoundBank.pcm(sfx), isNotEmpty);
        expect(SoundBank.pcm(sfx), same(SoundBank.pcm(sfx)));
      }
    });
  });
}
