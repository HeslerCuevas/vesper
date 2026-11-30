import 'dart:async';

import 'package:clock/clock.dart';

import '../../services/vesper_log.dart';
import '../cards/card_repository.dart';

/// Where a card dissolves on screen (spec 03, 6.4). The sweeper asks it before deleting a
/// card the person can see, and never depends on how it draws.
abstract interface class DissolveStage {
  /// Whether [cardId] is on screen right now, so the Ash Dissolve is worth playing.
  bool isOnScreen(String cardId);

  /// Plays the dissolve of [cardId] and completes when it is over. The card stays hidden
  /// until [release] is called, so it never flashes back between the animation and the
  /// deletion. Must not throw; a failed animation just completes.
  Future<void> dissolve(String cardId);

  /// The card is deleted, or was kept after all (its expiry was cleared while it dissolved):
  /// stop hiding it.
  void release(String cardId);
}

/// Dissolves nothing: every card is deleted without an animation.
class NoDissolveStage implements DissolveStage {
  const NoDissolveStage();

  @override
  bool isOnScreen(String cardId) => false;

  @override
  Future<void> dissolve(String cardId) async {}

  @override
  void release(String cardId) {}
}

/// Dissolves cards whose `expiresAt` has passed (spec 03, task 6.2; REQ-BRW-04, GR-03).
///
/// - **When it runs:** at start, on resume, and on a timer aimed at the next `expiresAt`
///   (never more than [maxSleep] ahead, so a changed clock or a missed wake is corrected
///   within the hour). [reschedule] re-aims the timer after an expiry changes.
/// - **How it deletes:** only through `CardRepository.deleteExpiredCard`, the one guarded
///   path. That call refuses a permanent or unexpired card, so a card that was cleared
///   ("Never") between the query and the delete is simply kept.
/// - **On screen:** a visible card plays the Ash Dissolve first, but the deletion is never
///   hostage to the animation: it runs when the animation ends or after [maxDissolve]
///   (1.5 s), whichever comes first. A card that is not visible is deleted at once.
/// - **Idempotent:** sweeps never overlap (a second call joins the one in flight), a card
///   that is already gone is a no-op, and a sweep with nothing due changes nothing.
/// - **Failure:** an error on one card is logged and the rest continue. The card is tried
///   again on the next sweep.
class ExpirySweeper {
  ExpirySweeper({
    required this._repository,
    this._stage = const NoDissolveStage(),
    DateTime Function()? now,
    this.maxDissolve = const Duration(milliseconds: 1500),
    this.maxSleep = const Duration(hours: 1),
    void Function(String message)? log,
  }) : _now = now ?? (() => clock.now()),
       _log = log ?? vesperLog;

  final CardRepository _repository;
  final DissolveStage _stage;
  final DateTime Function() _now;
  final void Function(String message) _log;

  /// The longest a dissolve may hold up the deletion.
  final Duration maxDissolve;

  /// The longest the timer sleeps before it looks again.
  final Duration maxSleep;

  Timer? _timer;
  Future<int>? _inFlight;
  bool _started = false;
  bool _disposed = false;
  DateTime? _nextWake;

  /// When the timer will next wake the sweeper, or null when nothing is scheduled.
  DateTime? get nextWake => _nextWake;

  /// Whether the sweeper has been started and is keeping its timer.
  bool get isRunning => _started && !_disposed;

  /// Sweeps now, then keeps sweeping on a timer aimed at the next expiry.
  Future<int> start() {
    _started = true;
    return sweep();
  }

  /// The app came back to the foreground: the clock may have moved a long way.
  Future<int> resume() => _started ? sweep() : start();

  /// An expiry was set, changed or cleared: aim the timer again.
  Future<void> reschedule() async {
    if (isRunning) await _schedule();
  }

  /// Deletes every card that is due. Returns how many it deleted. Safe to call at any time
  /// and as often as you like.
  Future<int> sweep() => _inFlight ??= _sweepOnce().whenComplete(() => _inFlight = null);

  Future<int> _sweepOnce() async {
    var deleted = 0;
    // A card that fails stays out of this sweep so one bad card cannot spin the loop.
    final skipped = <String>{};
    try {
      // Re-query after each pass: a card can fall due while the animation of another plays.
      for (var pass = 0; pass < 8 && !_disposed; pass++) {
        final due = [
          for (final c in await _repository.expiredAsOf(_now()))
            if (!skipped.contains(c.id)) c.id,
        ];
        if (due.isEmpty) break;
        for (final id in due) {
          if (_disposed) break;
          if (await _dissolveOne(id)) {
            deleted++;
          } else {
            skipped.add(id);
          }
        }
      }
    } on Object catch (error, stack) {
      _log('Expiry sweep failed, will retry: $error\n$stack');
    } finally {
      if (_started && !_disposed) await _schedule();
    }
    return deleted;
  }

  /// Dissolves and deletes one due card. Returns whether it was deleted.
  Future<bool> _dissolveOne(String id) async {
    var animated = false;
    try {
      if (_stage.isOnScreen(id)) {
        animated = true;
        await _stage.dissolve(id).timeout(maxDissolve, onTimeout: () {}).catchError((Object e) {
          // A broken animation never blocks the deletion.
          _log('Ash dissolve of $id failed, deleting without it: $e');
        });
      }
      return await _repository.deleteExpiredCard(id, _now());
    } on PermanentCardDeletionError {
      // Cleared ("Never") while it was waiting: it lives.
      return false;
    } on CardNotExpiredError {
      // Moved to a later time while it was waiting: it lives until then.
      return false;
    } on Object catch (error, stack) {
      _log('Could not dissolve card $id, will retry: $error\n$stack');
      return false;
    } finally {
      if (animated) _stage.release(id);
    }
  }

  Future<void> _schedule() async {
    _timer?.cancel();
    _timer = null;
    _nextWake = null;
    if (_disposed) return;
    try {
      final now = _now();
      final next = await _repository.nextExpiryAfter(now);
      if (_disposed || next == null) return;
      var delay = next.difference(now);
      if (delay > maxSleep) delay = maxSleep;
      if (delay.isNegative) delay = Duration.zero;
      // A hair of slack so the clock has certainly passed the deadline when the timer fires.
      delay += const Duration(milliseconds: 2);
      _timer?.cancel();
      _nextWake = now.add(delay);
      _timer = Timer(delay, () {
        _timer = null;
        _nextWake = null;
        unawaited(sweep());
      });
    } on Object catch (error) {
      _log('Could not schedule the next expiry: $error');
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _nextWake = null;
  }
}
