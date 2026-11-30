import 'dart:ui' show AppLifecycleState;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/expiry/expiry_sweeper.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/expiry/expiry_providers.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/ash_dissolve.dart';
import 'package:vesper/fx/ash_stage.dart';
import 'package:vesper/fx/mist_veil.dart';
import 'package:vesper/fx/shader_cache.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 03 tasks 6.2, 6.4 and 6.5 end to end: the sweeper finds an expired card on screen,
/// the Ash Dissolve plays over it, the card is deleted through the guarded path within
/// 1.5 s, and the crackle and haptic hook fire once.
final _now = DateTime(2025, 11, 19, 21, 30);

void main() {
  late DateTime clockNow;
  late List<String> started;

  void inApp(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) async {
        clockNow = _now;
        started = [];
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        try {
          await withClock(Clock(() => clockNow), () => body(tester));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

  /// Pumps the app with [cards] and the sweeper's stage wired to a counting hook.
  Future<(CardRepository, ExpirySweeper)> pumpApp(
    WidgetTester tester,
    List<MemoryCard> cards, {
    bool reduced = false,
  }) async {
    final db = memoryDatabase();
    final repo = CardRepository(db, MediaStore(db));
    await tester.runAsync(() => storeAll(repo, cards));
    final shaders = ShaderCache();
    await tester.runAsync(() => shaders.preload(VesperShaders.ash));
    await pumpVesper(
      tester,
      database: db,
      settings: SettingsState(reducedMotion: reduced),
      overrides: [
        shaderCacheProvider.overrideWithValue(shaders),
        dissolveStartHookProvider.overrideWithValue(() => started.add('start')),
      ],
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
    return (repo, container.read(expirySweeperProvider));
  }

  /// Runs [future] to completion, giving the engine real time between 50 ms frames. Returns the
  /// virtual milliseconds that passed and what was seen on screen on the way.
  Future<({int ms, bool sawOverlay, bool cardHidden})> runUntilDone(
    WidgetTester tester,
    Future<Object?> future,
  ) async {
    var done = false;
    future.whenComplete(() => done = true).ignore();
    var ms = 0;
    var sawOverlay = false;
    var hidden = false;
    while (!done && ms < 4000) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 50));
      ms += 50;
      if (find.byType(AshDissolveOverlay).evaluate().isNotEmpty) sawOverlay = true;
      final stage = ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
          .read(ashStageProvider);
      if (stage.isHidden('parking')) hidden = true;
    }
    return (ms: ms, sawOverlay: sawOverlay, cardHidden: hidden);
  }

  MemoryCard card(String id, String headline, {Duration? expiresIn, bool pinned = false}) =>
      makeCard(
        id,
        createdAt: DateTime(2025, 11, 19, 20, 12),
        headline: headline,
        text: 'Text of $headline.',
        pinned: pinned,
        expiresAt: expiresIn == null ? null : _now.add(expiresIn),
      );

  Future<MemoryCard?> stored(WidgetTester tester, CardRepository repo, String id) async =>
      await tester.runAsync<MemoryCard?>(() => repo.get(id));

  inApp('an expired card on screen turns to ash and is deleted within 1.5 s', (tester) async {
    final (repo, sweeper) = await pumpApp(tester, [
      card('rain', 'The room after rain'),
      card('parking', 'Parking spot', expiresIn: const Duration(minutes: 8)),
    ]);
    expect(find.byType(IndexCard), findsNWidgets(2));
    expect(sweeper.maxDissolve, const Duration(milliseconds: 1500));

    clockNow = _now.add(const Duration(minutes: 8, seconds: 1));
    final run = await runUntilDone(tester, sweeper.sweep());

    expect(run.sawOverlay, isTrue, reason: 'the ash was drawn over the card');
    expect(run.cardHidden, isTrue, reason: 'the card was hidden while it dissolved');
    expect(run.ms, lessThanOrEqualTo(1700), reason: '1,200 ms of ash, within the 1.5 s limit');
    expect(await stored(tester, repo, 'parking'), isNull, reason: 'deleted');
    expect(await stored(tester, repo, 'rain'), isNotNull, reason: 'a permanent card is untouched');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(IndexCard), findsOneWidget);
    expect(find.byType(AshDissolveOverlay), findsNothing);
    expect(started, ['start'], reason: 'one crackle and haptic for one dissolve');
  });

  inApp('reduced motion fades in 200 ms and still deletes the card', (tester) async {
    final (repo, sweeper) = await pumpApp(tester, [
      card('rain', 'The room after rain'),
      card('parking', 'Parking spot', expiresIn: const Duration(minutes: 8)),
    ], reduced: true);
    clockNow = _now.add(const Duration(minutes: 9));
    final run = await runUntilDone(tester, sweeper.sweep());
    expect(run.sawOverlay, isTrue);
    expect(run.ms, lessThanOrEqualTo(700));
    expect(await stored(tester, repo, 'parking'), isNull);
  });

  inApp('a card that is not on screen is deleted at once, with no animation', (tester) async {
    final (repo, sweeper) = await pumpApp(tester, [
      card('rain', 'The room after rain', pinned: true),
      card('parking', 'Parking spot', expiresIn: const Duration(minutes: 8)),
    ]);
    // The Pinned tab does not build the expiring card.
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
        .read(streamTabProvider.notifier)
        .select(StreamTab.pinned);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(IndexCard), findsOneWidget);

    clockNow = _now.add(const Duration(minutes: 9));
    final run = await runUntilDone(tester, sweeper.sweep());
    expect(run.sawOverlay, isFalse);
    expect(run.ms, lessThanOrEqualTo(100));
    expect(await stored(tester, repo, 'parking'), isNull);
    expect(started, isEmpty, reason: 'nothing dissolved on screen');
  });

  inApp('a card cleared with Never while it dissolves is kept and shown again', (tester) async {
    final (repo, sweeper) = await pumpApp(tester, [
      card('parking', 'Parking spot', expiresIn: const Duration(minutes: 8)),
    ]);
    clockNow = _now.add(const Duration(minutes: 9));
    final future = sweeper.sweep();
    // Mid-animation, the user chooses Never.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => repo.setExpiry('parking', null));
    final run = await runUntilDone(tester, future);
    expect(run.ms, lessThanOrEqualTo(1700));
    expect(await stored(tester, repo, 'parking'), isNotNull);
    await tester.pump(const Duration(milliseconds: 300));
    final stage = ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
        .read(ashStageProvider);
    expect(stage.isHidden('parking'), isFalse);
    expect(find.byType(IndexCard), findsOneWidget);
  });

  inApp('coming back to the foreground sweeps what expired while the app was away', (tester) async {
    final (repo, sweeper) = await pumpApp(tester, [
      card('rain', 'The room after rain'),
      card('parking', 'Parking spot', expiresIn: const Duration(minutes: 8)),
    ]);
    final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
    container.read(expirySweeperLifecycleProvider);
    await tester.runAsync(sweeper.start);
    expect(sweeper.isRunning, isTrue);

    // Away for an hour: hidden, then back.
    final binding = tester.binding;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    clockNow = _now.add(const Duration(hours: 1));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    for (var i = 0; i < 60 && await stored(tester, repo, 'parking') != null; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(await stored(tester, repo, 'parking'), isNull);
    expect(await stored(tester, repo, 'rain'), isNotNull);
  });
}
