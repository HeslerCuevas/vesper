import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_repository.dart';
import '../media/media_store.dart';
import 'digest_api.dart';
import 'digest_applier.dart';
import 'digest_request_builder.dart';
import 'local_digest.dart';
import 'outbox_repository.dart';

/// Every number the worker's timing depends on, so tests can use small ones.
class OutboxConfig {
  const OutboxConfig({
    this.maxConcurrent = 2,
    this.baseBackoff = const Duration(seconds: 2),
    this.maxBackoff = const Duration(minutes: 5),
    this.jitter = 0.2,
    this.unreachableGrace = const Duration(seconds: 30),
    this.maxFailedAttempts = 5,
    this.pollDelays = const [Duration(seconds: 1), Duration(seconds: 2), Duration(seconds: 3)],
    this.pollEvery = const Duration(seconds: 5),
    this.pollTimeout = const Duration(minutes: 3),
    this.redivineDelay = const Duration(minutes: 15),
    this.quotaPause = const Duration(hours: 1),
  });

  /// At most this many cards digest at once (and one job per card).
  final int maxConcurrent;

  /// The backoff after the n-th failure is `min(maxBackoff, baseBackoff * 2^n)`, +-[jitter].
  final Duration baseBackoff;
  final Duration maxBackoff;
  final double jitter;

  /// Fall back to the local digest once the backend has been unreachable this long, or
  /// after [maxFailedAttempts] failures in a row, whichever comes first.
  final Duration unreachableGrace;
  final int maxFailedAttempts;

  /// Poll schedule: the first polls at [pollDelays], then every [pollEvery], until
  /// [pollTimeout] after the digest was accepted.
  final List<Duration> pollDelays;
  final Duration pollEvery;
  final Duration pollTimeout;

  /// How long a locally digested card waits before the next remote re-divine.
  final Duration redivineDelay;

  /// How long live AI stays paused after `429 quota_exhausted`.
  final Duration quotaPause;
}

class _PollState {
  _PollState(this.startedAt);

  final DateTime startedAt;
  int polls = 0;
}

/// The digestion outbox worker (spec 02 task 6.1, Requirements 7.2 and 7.3).
///
/// A persisted state machine, not a long-running coroutine: every pass of [runDue] does
/// ONE step for each due job (submit, or poll once) and writes down what happens next in
/// the `outbox_jobs` row. So it resumes after a restart for free (a job with a remote id
/// polls, one without submits), it never blocks the UI, and tests drive it with a fake
/// clock and a fake [DigestApi] without any timers.
///
/// ```
/// queued ── submit: upload media, [embed neighbors], POST /v1/digest ──► queued (remote id)
/// queued (remote id) ── poll GET /v1/digest/{id} ──► queued | done (applied)
///                                  any failure ───► queued (backoff) ──► local digest
/// ```
///
/// With no [api] (no `VESPER_API_URL`) every job is digested locally and kept for a later
/// re-divine.
class OutboxWorker {
  OutboxWorker({
    required this.outbox,
    required this.cards,
    required this.media,
    required this.applier,
    required this.local,
    required this.api,
    this.config = const OutboxConfig(),
    this.autoRun = true,
    math.Random? random,
    void Function(String message)? log,
  }) : _random = random ?? math.Random(),
       _log = log ?? ((_) {});

  final OutboxRepository outbox;
  final CardRepository cards;
  final MediaStore media;
  final DigestApplier applier;
  final LocalDigest local;

  /// Null when the build has no API URL.
  final DigestApi? api;
  final OutboxConfig config;

  /// When false, [wake] and the timer do nothing and only an explicit [runDue] works.
  /// Widget tests build the whole app without a live worker this way.
  final bool autoRun;
  final math.Random _random;
  final void Function(String message) _log;

  final _active = <String>{};
  final _unreachableSince = <String, DateTime>{};
  final _polls = <String, _PollState>{};
  DateTime? _quotaPausedUntil;
  final _pauseChanges = ValueNotifier<DateTime?>(null);

  Timer? _timer;
  bool _passRunning = false;
  bool _passAgain = false;
  bool _disposed = false;

  /// Changes when the quota pause starts, so Settings can show "Live AI paused for today"
  /// without polling. The value is when the pause ends; read [liveAiPausedUntil] for
  /// whether it is still in force.
  ValueListenable<DateTime?> get liveAiPauseChanges => _pauseChanges;

  /// While set and in the future, new captures are digested locally ("Live AI paused").
  DateTime? get liveAiPausedUntil {
    final until = _quotaPausedUntil;
    return until != null && until.isAfter(clock.now()) ? until : null;
  }

  // ------------------------------------------------------------------ lifecycle

  /// Resumes whatever a restart interrupted and starts draining. Every queued job is made
  /// due, so a card waiting out a long backoff gets another try on launch.
  Future<void> start() async {
    await outbox.resumeInterrupted();
    await outbox.makeDueNow();
    wake();
  }

  /// Something changed (a new capture, the app came back, the network returned).
  void wake() {
    if (_disposed || !autoRun) return;
    unawaited(_drain());
  }

  /// A re-divine: makes every queued job due now, then drains.
  Future<void> redivineAll() async {
    await outbox.makeDueNow();
    wake();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _pauseChanges.dispose();
  }

  /// The retry icon (Requirement 7.4): re-queues only the card's failed steps.
  Future<bool> retryFailed(String cardId) async {
    final card = await cards.get(cardId);
    if (card == null) return false;
    // A card whose whole digestion failed has no step list: run every step again.
    final steps = card.digestion.failedSteps.isNotEmpty
        ? card.digestion.failedSteps
        : (card.digestion.status == DigestionStatus.failed
              ? CardRepository.stepsFor(card.modalities)
              : const <DigestStep>[]);
    if (steps.isEmpty) return false;
    final queued = await outbox.requeue(cardId, steps);
    if (!queued) return false;
    // Back to "Divining..." while it runs; the crew fields already on the card stay.
    await cards.writeDerived(
      card.copyWith(digestion: card.digestion.copyWith(status: DigestionStatus.divining)),
    );
    wake();
    return true;
  }

  // ------------------------------------------------------------------ the loop

  Future<void> _drain() async {
    if (_passRunning) {
      _passAgain = true;
      return;
    }
    _passRunning = true;
    try {
      do {
        _passAgain = false;
        await runDue();
      } while (_passAgain && !_disposed);
    } on Object catch (e) {
      _log('outbox pass failed: $e');
    } finally {
      _passRunning = false;
    }
    await _arm();
  }

  Future<void> _arm() async {
    _timer?.cancel();
    _timer = null;
    if (_disposed) return;
    final next = await outbox.nextDueAt();
    if (next == null || _disposed) return;
    var wait = next.difference(clock.now());
    // Never spin: even a job that is due right now waits a beat.
    if (wait < const Duration(milliseconds: 250)) wait = const Duration(milliseconds: 250);
    _timer = Timer(wait, () => unawaited(_drain()));
  }

  /// One pass: advances every job that is due, at most [OutboxConfig.maxConcurrent] at a
  /// time and one per card. Returns how many jobs it advanced.
  Future<int> runDue() async {
    final due = await outbox.due(clock.now());
    final queue = Queue<OutboxJob>.of(due);
    var advanced = 0;

    Future<void> lane() async {
      while (queue.isNotEmpty) {
        final job = queue.removeFirst();
        if (!_active.add(job.cardId)) continue;
        try {
          await _step(job);
          advanced++;
        } finally {
          _active.remove(job.cardId);
        }
      }
    }

    await Future.wait([for (var i = 0; i < config.maxConcurrent; i++) lane()]);
    return advanced;
  }

  // ------------------------------------------------------------------ one step

  Future<void> _step(OutboxJob job) async {
    try {
      await outbox.markRunning(job.id);
      await _advance(job);
    } on Object catch (e, stack) {
      // A bug must never lose a capture: log it and treat it as a failed attempt.
      _log('outbox step crashed for ${job.id}: $e\n$stack');
      await _recordFailure(job);
    }
  }

  Future<void> _advance(OutboxJob job) async {
    final card = await cards.get(job.cardId);
    if (card == null) {
      await outbox.markDone(job.id);
      return;
    }
    final now = clock.now();

    final api = this.api;
    if (api == null) {
      await _digestLocally(job, LocalDigestReason.noApiUrl);
      await outbox.reschedule(job.id, nextAt: now.add(config.redivineDelay), attempt: 0);
      return;
    }

    final pausedUntil = _quotaPausedUntil;
    if (pausedUntil != null && pausedUntil.isAfter(now)) {
      await _digestLocally(job, LocalDigestReason.quota);
      await outbox.reschedule(job.id, nextAt: pausedUntil, attempt: 0, clearRemoteJob: true);
      return;
    }

    try {
      if (job.remoteJobId == null) {
        await _submit(job, card, api);
      } else {
        await _poll(job, card, api);
      }
    } on DigestApiException catch (e) {
      await _handleApiError(job, e);
    } on MediaNotFoundError catch (e) {
      // The original is gone, so the crew can never see it. Keep what the Scribe made.
      _log('media missing for ${job.cardId}: $e');
      await _digestLocally(job, LocalDigestReason.rejected);
      await outbox.markFailed(job.id);
    }
  }

  // ------------------------------------------------------------------ submit

  Future<void> _submit(OutboxJob job, MemoryCard card, DigestApi api) async {
    final keys = await _uploadMedia(job, card, api);
    final neighbors = await _neighbors(card, api);
    final request = DigestRequestBuilder.build(
      card,
      job,
      uploadedKeys: keys,
      brainDump: await outbox.isBrainDump(card.id),
      neighbors: neighbors,
    );
    final accepted = await api.startDigest(request);

    final now = clock.now();
    _unreachableSince.remove(job.id);
    _polls[job.id] = _PollState(now);
    final settled = accepted.status == JobStatus.done || accepted.status == JobStatus.failed;
    await outbox.reschedule(
      job.id,
      nextAt: settled ? now : now.add(_pollDelay(0)),
      attempt: 0,
      remoteJobId: accepted.jobId,
    );
  }

  /// Uploads every image, file and the voice clip that is not up yet (a presigned PUT of
  /// the normalized MIME type) and returns `mediaId -> object key`.
  Future<Map<String, String>> _uploadMedia(OutboxJob job, MemoryCard card, DigestApi api) async {
    final keys = <String, String>{};
    for (final input in DigestRequestBuilder.mediaInputs(card)) {
      final mediaId = input.mediaId!;
      if (keys.containsKey(mediaId)) continue;
      final known = await outbox.uploadedKey(card.id, mediaId);
      if (known != null) {
        keys[mediaId] = known;
        continue;
      }
      final bytes = await media.read(mediaId);
      final mime = MediaMime.normalize(input.mime ?? (await media.describe(mediaId))?.mime ?? '');
      final ticket = await api.presignUpload(
        cardId: card.id,
        kind: DigestRequestBuilder.mediaKindOf(input.kind),
        mime: mime,
        sizeBytes: bytes.lengthInBytes,
      );
      await api.putObject(ticket, bytes);
      await outbox.saveUploadedKey(card.id, mediaId, ticket.key);
      keys[mediaId] = ticket.key;
    }
    return keys;
  }

  /// The Oracle's neighbors (Requirement 9.6): embed the provisional text, rank the local
  /// embeddings by cosine and send the top 5.
  ///
  /// The empty-text guard: a voice-only or image-only capture (or one whose trimmed text
  /// is under [DigestRequestBuilder.minEmbedTextChars] characters) has nothing to look up,
  /// so `/v1/embed` is not called at all and the request carries `neighbors: []`. Titan V2
  /// rejects empty input, and a failed lookup must never block the digestion either.
  Future<List<NeighborSummary>> _neighbors(MemoryCard card, DigestApi api) async {
    final text = DigestRequestBuilder.embedTextFor(card);
    if (text == null) return const [];
    try {
      final embedding = await api.embed(text);
      await cards.saveEmbedding(card.id, embedding);
      return await cards.nearestNeighbors(embedding, excludeId: card.id);
    } on DigestApiException catch (e) {
      // Out of quota is a verdict on the whole backend. Anything else only costs the
      // Oracle its neighbors; the digest request that follows tells us if we are offline.
      if (e.kind == DigestApiErrorKind.quotaExhausted) rethrow;
      _log('neighbor lookup skipped: $e');
      return const [];
    }
  }

  // ------------------------------------------------------------------ poll

  Future<void> _poll(OutboxJob job, MemoryCard card, DigestApi api) async {
    final result = await api.pollDigest(job.remoteJobId!);
    final now = clock.now();
    _unreachableSince.remove(job.id);

    switch (result.status) {
      case JobStatus.queued || JobStatus.running:
        final state = _polls.putIfAbsent(job.id, () => _PollState(now));
        if (now.difference(state.startedAt) >= config.pollTimeout) {
          // The remote job went quiet. The server would hand the same stuck job back for
          // the same key, so the next try uses a fresh one.
          _polls.remove(job.id);
          await _recordFailure(job, clearRemoteJob: true, freshKey: true);
          return;
        }
        state.polls++;
        await outbox.reschedule(
          job.id,
          nextAt: now.add(_pollDelay(state.polls)),
          attempt: job.attempt,
        );

      case JobStatus.done:
        _polls.remove(job.id);
        final outcome = await applier.apply(
          result,
          requestedSteps: job.steps,
          brainDump: await outbox.isBrainDump(card.id),
        );
        // The card may have dissolved meanwhile; either way this job is finished.
        await outbox.markDone(job.id);
        if (outcome != null && outcome.failedSteps.isNotEmpty) {
          _log('${card.id}: steps failed: ${outcome.failedSteps.map((s) => s.name).join(', ')}');
        }

      case JobStatus.failed:
        _polls.remove(job.id);
        switch (result.error?.code) {
          case DigestErrorCode.quotaExhausted:
            await _onQuota(job, null);
          case DigestErrorCode.invalidRequest:
            await _digestLocally(job, LocalDigestReason.rejected);
            await outbox.markFailed(job.id);
          case _:
            // Upstream trouble or an internal error on the server: try again from the top
            // (the server lets a failed job start over under the same key).
            await _recordFailure(job, clearRemoteJob: true);
        }
    }
  }

  Duration _pollDelay(int pollsSoFar) =>
      pollsSoFar < config.pollDelays.length ? config.pollDelays[pollsSoFar] : config.pollEvery;

  // ------------------------------------------------------------------ failures

  Future<void> _handleApiError(OutboxJob job, DigestApiException e) async {
    _log('${job.cardId}: $e');
    switch (e.kind) {
      case DigestApiErrorKind.unreachable:
        await _recordFailure(job);
      case DigestApiErrorKind.quotaExhausted:
        await _onQuota(job, e.retryAfter);
      case DigestApiErrorKind.invalidRequest:
        await _digestLocally(job, LocalDigestReason.rejected);
        await outbox.markFailed(job.id);
      case DigestApiErrorKind.notFound:
        // The remote job expired (24 h). Start over right away; idempotency makes it safe.
        _polls.remove(job.id);
        await outbox.reschedule(
          job.id,
          nextAt: clock.now(),
          attempt: job.attempt,
          clearRemoteJob: true,
        );
    }
  }

  Future<void> _onQuota(OutboxJob job, Duration? retryAfter) async {
    final now = clock.now();
    final pause = retryAfter != null && retryAfter > config.quotaPause
        ? retryAfter
        : config.quotaPause;
    _quotaPausedUntil = now.add(pause);
    _pauseChanges.value = _quotaPausedUntil;
    await _digestLocally(job, LocalDigestReason.quota);
    await outbox.reschedule(job.id, nextAt: now.add(pause), attempt: 0, clearRemoteJob: true);
  }

  /// One failed attempt. Backs off, and once the backend has been out of reach for
  /// [OutboxConfig.unreachableGrace] (or [OutboxConfig.maxFailedAttempts] attempts have
  /// failed) digests locally and parks the job until the next re-divine.
  Future<void> _recordFailure(
    OutboxJob job, {
    bool clearRemoteJob = false,
    bool freshKey = false,
  }) async {
    final now = clock.now();
    final since = _unreachableSince.putIfAbsent(job.id, () => now);
    final attempts = job.attempt + 1;
    final giveUp =
        now.difference(since) >= config.unreachableGrace || attempts >= config.maxFailedAttempts;

    if (giveUp) {
      _unreachableSince.remove(job.id);
      await _digestLocally(job, LocalDigestReason.unreachable);
      await outbox.reschedule(
        job.id,
        nextAt: now.add(_jittered(config.redivineDelay)),
        attempt: 0,
        clearRemoteJob: true,
        contentHash: freshKey ? OutboxRepository.rehash(job.contentHash, now) : null,
      );
      return;
    }
    await outbox.reschedule(
      job.id,
      nextAt: now.add(backoff(job.attempt)),
      attempt: attempts,
      clearRemoteJob: clearRemoteJob,
      contentHash: freshKey ? OutboxRepository.rehash(job.contentHash, now) : null,
    );
  }

  /// `min(maxBackoff, baseBackoff * 2^attempt)`, jittered by +-[OutboxConfig.jitter].
  /// [attempt] counts failures so far, so the first retry waits `baseBackoff`.
  Duration backoff(int attempt) {
    final exp = math.min(attempt, 30);
    final raw = config.baseBackoff * math.pow(2, exp).toInt();
    final capped = raw > config.maxBackoff ? config.maxBackoff : raw;
    return _jittered(capped);
  }

  Duration _jittered(Duration d) {
    final spread = (_random.nextDouble() * 2 - 1) * config.jitter;
    return Duration(microseconds: (d.inMicroseconds * (1 + spread)).round());
  }

  Future<void> _digestLocally(OutboxJob job, LocalDigestReason reason) =>
      local.apply(job.cardId, steps: job.steps, reason: reason);
}
