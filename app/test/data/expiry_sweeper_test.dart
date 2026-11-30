import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/expiry/expiry_sweeper.dart';
import 'package:vesper/data/media/media_store.dart';

import '../support/card_factory.dart';

/// A stage that records what the sweeper asked of it.
class _Stage implements DissolveStage {
  _Stage({this.onScreen = const {}, this.play});

  final Set<String> onScreen;

  /// What "playing" does; null completes at once.
  final Future<void> Function(String id)? play;

  final List<String> events = [];
  final Set<String> hidden = {};

  @override
  bool isOnScreen(String cardId) => onScreen.contains(cardId);

  @override
  Future<void> dissolve(String cardId) async {
    events.add('dissolve:$cardId');
    hidden.add(cardId);
    await play?.call(cardId);
    events.add('dissolved:$cardId');
  }

  @override
  void release(String cardId) {
    events.add('release:$cardId');
    hidden.remove(cardId);
  }
}

/// A repository whose delete fails for [broken] cards.
class _FlakyRepository extends CardRepository {
  _FlakyRepository(super.db, super.media, this.broken);

  final Set<String> broken;
  final List<String> attempts = [];

  @override
  Future<bool> deleteExpiredCard(String id, DateTime now) {
    attempts.add(id);
    if (broken.contains(id)) throw StateError('disk is full');
    return super.deleteExpiredCard(id, now);
  }
}

void main() {
  late VesperDatabase db;
  late CardRepository repo;
  final t0 = DateTime.utc(2026, 11, 29, 12);
  var now = t0;
  final logs = <String>[];

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    repo = CardRepository(db, MediaStore(db));
    now = t0;
    logs.clear();
  });
  tearDown(() => db.close());

  ExpirySweeper sweeper({
    DissolveStage stage = const NoDissolveStage(),
    CardRepository? repository,
    Duration maxDissolve = const Duration(milliseconds: 1500),
    Duration maxSleep = const Duration(hours: 1),
  }) => ExpirySweeper(
    repository: repository ?? repo,
    stage: stage,
    now: () => now,
    maxDissolve: maxDissolve,
    maxSleep: maxSleep,
    log: logs.add,
  );

  Future<void> put(String id, {Duration? expiresIn}) => repo.upsert(
    makeCard(
      id,
      createdAt: t0,
      text: 'Note $id',
      expiresAt: expiresIn == null ? null : t0.add(expiresIn),
    ),
  );

  group('sweep', () {
    test('deletes exactly the cards that are due and keeps the permanent ones', () async {
      await put('perm');
      await put('soon', expiresIn: const Duration(minutes: 8));
      await put('later', expiresIn: const Duration(days: 2));
      final s = sweeper();
      expect(await s.sweep(), 0, reason: 'nothing is due yet');

      now = t0.add(const Duration(minutes: 8));
      expect(await s.sweep(), 1, reason: 'due at the exact instant');
      expect(await repo.get('soon'), isNull);
      expect(await repo.get('perm'), isNotNull);
      expect(await repo.get('later'), isNotNull);

      now = t0.add(const Duration(days: 400));
      expect(await s.sweep(), 1);
      expect(await repo.get('later'), isNull);
      expect(await repo.get('perm'), isNotNull, reason: 'a permanent card outlives any clock');
      s.dispose();
    });

    test('is idempotent: a second sweep and two at once delete nothing twice', () async {
      await put('a', expiresIn: const Duration(minutes: 1));
      await put('b', expiresIn: const Duration(minutes: 2));
      now = t0.add(const Duration(hours: 1));
      final s = sweeper();
      final both = await Future.wait([s.sweep(), s.sweep()]);
      expect(both, [2, 2], reason: 'the second call joins the sweep in flight');
      expect(await s.sweep(), 0);
      expect(await repo.count(), 0);
      s.dispose();
    });

    test('a card cleared with Never while it waits is kept', () async {
      await put('a', expiresIn: const Duration(minutes: 1));
      now = t0.add(const Duration(minutes: 5));
      final stage = _Stage(onScreen: {'a'}, play: (id) => repo.setExpiry(id, null));
      final s = sweeper(stage: stage);
      expect(await s.sweep(), 0);
      expect(await repo.get('a'), isNotNull);
      expect(stage.hidden, isEmpty, reason: 'it is shown again');
      expect(logs, isEmpty, reason: 'keeping a card is not an error');
      s.dispose();
    });

    test('one failing card is logged and the rest are still dissolved', () async {
      await put('bad', expiresIn: const Duration(minutes: 1));
      await put('good', expiresIn: const Duration(minutes: 2));
      now = t0.add(const Duration(hours: 1));
      final flaky = _FlakyRepository(db, MediaStore(db), {'bad'});
      final s = sweeper(repository: flaky);
      expect(await s.sweep(), 1);
      expect(await repo.get('good'), isNull);
      expect(await repo.get('bad'), isNotNull, reason: 'tried again on the next sweep');
      expect(logs.single, contains('bad'));
      expect(flaky.attempts.where((id) => id == 'bad'), hasLength(1), reason: 'no spinning');
      s.dispose();
    });
  });

  group('the Ash Dissolve', () {
    test('a visible card plays first and is deleted after; the stage then lets go', () async {
      await put('seen', expiresIn: const Duration(minutes: 1));
      await put('unseen', expiresIn: const Duration(minutes: 1));
      now = t0.add(const Duration(minutes: 2));
      final stage = _Stage(
        onScreen: {'seen'},
        play: (id) async =>
            expect(await repo.get(id), isNotNull, reason: 'still there while playing'),
      );
      final s = sweeper(stage: stage);
      expect(await s.sweep(), 2);
      expect(stage.events, ['dissolve:seen', 'dissolved:seen', 'release:seen']);
      expect(await repo.count(), 0);
      s.dispose();
    });

    test('an animation that never ends cannot hold the deletion past the limit', () async {
      await put('a', expiresIn: const Duration(minutes: 1));
      now = t0.add(const Duration(minutes: 2));
      final stage = _Stage(onScreen: {'a'}, play: (_) => Completer<void>().future);
      final s = sweeper(stage: stage, maxDissolve: const Duration(milliseconds: 120));
      final watch = Stopwatch()..start();
      expect(await s.sweep(), 1);
      expect(watch.elapsedMilliseconds, lessThan(1500));
      expect(await repo.get('a'), isNull);
      expect(stage.hidden, isEmpty);
      s.dispose();
    });

    test('the default limit is 1.5 s', () {
      final s = sweeper();
      expect(s.maxDissolve, const Duration(milliseconds: 1500));
      s.dispose();
    });

    test('an animation that throws still lets the card be deleted', () async {
      await put('a', expiresIn: const Duration(minutes: 1));
      now = t0.add(const Duration(minutes: 2));
      final stage = _Stage(onScreen: {'a'}, play: (_) async => throw StateError('no gpu'));
      final s = sweeper(stage: stage);
      expect(await s.sweep(), 1);
      expect(await repo.get('a'), isNull);
      expect(logs.single, contains('no gpu'));
      s.dispose();
    });
  });

  group('the timer', () {
    test('start sweeps what expired while the app was closed', () async {
      await put('old', expiresIn: const Duration(minutes: 1));
      await put('perm');
      now = t0.add(const Duration(days: 3));
      final s = sweeper();
      expect(await s.start(), 1);
      expect(await repo.get('old'), isNull);
      expect(s.isRunning, isTrue);
      s.dispose();
      expect(s.isRunning, isFalse);
    });

    test('sleeps until the next expiry, never longer than the cap', () async {
      await put('soon', expiresIn: const Duration(minutes: 8));
      final s = sweeper();
      await s.start();
      expect(s.nextWake!.difference(now), const Duration(minutes: 8, milliseconds: 2));
      s.dispose();

      await repo.setExpiry('soon', t0.add(const Duration(days: 10)));
      final capped = sweeper(maxSleep: const Duration(hours: 1));
      await capped.start();
      expect(capped.nextWake!.difference(now), const Duration(hours: 1, milliseconds: 2));
      capped.dispose();
    });

    test('reschedule follows an expiry that moves closer or is cleared', () async {
      await put('a', expiresIn: const Duration(days: 1));
      final s = sweeper();
      await s.start();
      expect(s.nextWake!.difference(now), const Duration(hours: 1, milliseconds: 2));

      await repo.setExpiry('a', t0.add(const Duration(minutes: 2)));
      await s.reschedule();
      expect(s.nextWake!.difference(now), const Duration(minutes: 2, milliseconds: 2));

      await repo.setExpiry('a', null);
      await s.reschedule();
      expect(s.nextWake, isNull, reason: 'nothing is waiting, so nothing is scheduled');
      s.dispose();
    });

    test('wakes by itself and dissolves the card when its time comes', () async {
      final soon = DateTime.now().toUtc().add(const Duration(milliseconds: 150));
      await repo.upsert(makeCard('a', createdAt: t0, text: 'Soon', expiresAt: soon));
      final real = ExpirySweeper(repository: repo, log: logs.add);
      await real.start();
      expect(await repo.get('a'), isNotNull);
      for (var i = 0; i < 40 && await repo.get('a') != null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(await repo.get('a'), isNull);
      real.dispose();
    });

    test('resume sweeps, and starts the sweeper if it was not yet started', () async {
      await put('a', expiresIn: const Duration(minutes: 1));
      now = t0.add(const Duration(hours: 5));
      final s = sweeper();
      expect(s.isRunning, isFalse);
      expect(await s.resume(), 1);
      expect(s.isRunning, isTrue);
      s.dispose();
    });
  });
}
