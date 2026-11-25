import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';

/// `queued | running | done | failed` (the `state` column).
abstract final class OutboxState {
  static const queued = 'queued';
  static const running = 'running';
  static const done = 'done';

  /// The backend rejected the request itself; retrying cannot help.
  static const failed = 'failed';
}

/// One digestion job, read from the `outbox_jobs` table.
class OutboxJob {
  const OutboxJob({
    required this.id,
    required this.cardId,
    required this.contentHash,
    required this.steps,
    required this.attempt,
    required this.nextAt,
    required this.state,
    required this.remoteJobId,
    required this.createdAt,
  });

  factory OutboxJob.fromRow(OutboxJobRow row) => OutboxJob(
    id: row.id,
    cardId: row.cardId,
    contentHash: row.contentHash,
    steps: [
      for (final name in row.steps)
        for (final step in DigestStep.values)
          if (step.name == name) step,
    ],
    attempt: row.attempt,
    nextAt: row.nextAt,
    state: row.state,
    remoteJobId: row.remoteJobId,
    createdAt: row.createdAt,
  );

  final String id;
  final String cardId;
  final String contentHash;
  final List<DigestStep> steps;
  final int attempt;
  final DateTime nextAt;
  final String state;
  final String? remoteJobId;
  final DateTime createdAt;
}

/// The persistent digestion queue (spec 02 task 6.1). Everything the worker needs to
/// resume after a restart lives here: the job row, the remote job id once the backend
/// accepted it, the keys of media already uploaded, and the Brain Dump flag.
class OutboxRepository {
  OutboxRepository(this._db);

  final VesperDatabase _db;

  Future<OutboxJob?> get(String jobId) async {
    final row = await (_db.select(
      _db.outboxJobs,
    )..where((j) => j.id.equals(jobId))).getSingleOrNull();
    return row == null ? null : OutboxJob.fromRow(row);
  }

  Future<OutboxJob?> forCard(String cardId) async {
    final row = await (_db.select(
      _db.outboxJobs,
    )..where((j) => j.cardId.equals(cardId))).getSingleOrNull();
    return row == null ? null : OutboxJob.fromRow(row);
  }

  /// Queued jobs whose time has come, oldest due first.
  Future<List<OutboxJob>> due(DateTime now, {int limit = 20}) async {
    final rows =
        await (_db.select(_db.outboxJobs)
              ..where(
                (j) =>
                    j.state.equals(OutboxState.queued) &
                    j.nextAt.isSmallerOrEqualValue(_micros(now)),
              )
              ..orderBy([(j) => OrderingTerm.asc(j.nextAt), (j) => OrderingTerm.asc(j.id)])
              ..limit(limit))
            .get();
    return [for (final row in rows) OutboxJob.fromRow(row)];
  }

  /// When the earliest queued job is due, or null with nothing queued.
  Future<DateTime?> nextDueAt() async {
    final earliest = _db.outboxJobs.nextAt.min();
    final row =
        await (_db.selectOnly(_db.outboxJobs)
              ..addColumns([earliest])
              ..where(_db.outboxJobs.state.equals(OutboxState.queued)))
            .getSingle();
    final micros = row.read(earliest);
    return micros == null ? null : DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true);
  }

  static int _micros(DateTime at) => at.toUtc().microsecondsSinceEpoch;

  /// Puts jobs a crash or a restart left `running` back in the queue. Their remote job id
  /// is kept, so the poll resumes instead of starting a second remote job.
  Future<int> resumeInterrupted() =>
      (_db.update(_db.outboxJobs)..where((j) => j.state.equals(OutboxState.running))).write(
        const OutboxJobsCompanion(state: Value(OutboxState.queued)),
      );

  /// Makes every queued job due now. A re-divine on launch, on app resume and when the
  /// network is back: jobs waiting out a long backoff get another go.
  Future<int> makeDueNow({DateTime? now}) {
    final at = (now ?? clock.now()).toUtc();
    return (_db.update(_db.outboxJobs)..where(
          (j) => j.state.equals(OutboxState.queued) & j.nextAt.isBiggerThanValue(_micros(at)),
        ))
        .write(OutboxJobsCompanion(nextAt: Value(at)));
  }

  Future<void> markRunning(String jobId) => _update(jobId, state: OutboxState.running);

  /// Back in the queue to run at [nextAt]. [attempt] is the failure count that drives the
  /// backoff; [remoteJobId] is kept as given unless [clearRemoteJob] is set.
  Future<void> reschedule(
    String jobId, {
    required DateTime nextAt,
    required int attempt,
    String? remoteJobId,
    bool clearRemoteJob = false,
    String? contentHash,
  }) => (_db.update(_db.outboxJobs)..where((j) => j.id.equals(jobId))).write(
    OutboxJobsCompanion(
      state: const Value(OutboxState.queued),
      attempt: Value(attempt),
      nextAt: Value(nextAt.toUtc()),
      remoteJobId: clearRemoteJob
          ? const Value(null)
          : (remoteJobId == null ? const Value.absent() : Value(remoteJobId)),
      contentHash: contentHash == null ? const Value.absent() : Value(contentHash),
    ),
  );

  /// A new content hash derived from [hash]. The backend keys idempotency on
  /// `cardId + contentHash + steps`, so a deliberate second try must not be answered with
  /// the first one's (stuck or partly failed) job.
  static String rehash(String hash, DateTime at) =>
      sha256.convert(utf8.encode('$hash|retry|${at.toUtc().microsecondsSinceEpoch}')).toString();

  Future<void> markDone(String jobId) => _update(jobId, state: OutboxState.done);

  Future<void> markFailed(String jobId) => _update(jobId, state: OutboxState.failed);

  Future<void> _update(String jobId, {required String state}) => (_db.update(
    _db.outboxJobs,
  )..where((j) => j.id.equals(jobId))).write(OutboxJobsCompanion(state: Value(state)));

  /// Re-queues a card's job for just [steps] (the retry icon and the manual re-divine,
  /// Requirement 7.4). The job restarts from scratch: no remote job, no failures counted,
  /// due now.
  ///
  /// The backend's idempotency key is `cardId + contentHash + steps`. A retry of the same
  /// steps must not be answered with the earlier (partly failed) job, so each re-queue
  /// derives a new content hash from the old one.
  Future<bool> requeue(String cardId, List<DigestStep> steps, {DateTime? now}) async {
    if (steps.isEmpty) return false;
    final job = await forCard(cardId);
    if (job == null) return false;
    final at = (now ?? clock.now()).toUtc();
    final hash = rehash(job.contentHash, at);
    await (_db.update(_db.outboxJobs)..where((j) => j.id.equals(job.id))).write(
      OutboxJobsCompanion(
        steps: Value([for (final s in steps) s.name]),
        contentHash: Value(hash),
        attempt: const Value(0),
        nextAt: Value(at),
        state: const Value(OutboxState.queued),
        remoteJobId: const Value(null),
      ),
    );
    return true;
  }

  // -------------------------------------------------------------- small durable notes

  static String _uploadKey(String cardId, String mediaId) => 'outbox_upload:$cardId:$mediaId';
  static String _brainDumpKey(String cardId) => 'outbox_brain_dump:$cardId';

  /// The object key a media file was already uploaded to, so a retry skips the upload.
  Future<String?> uploadedKey(String cardId, String mediaId) =>
      _getSetting(_uploadKey(cardId, mediaId));

  Future<void> saveUploadedKey(String cardId, String mediaId, String key) =>
      _setSetting(_uploadKey(cardId, mediaId), key);

  /// Marks the card's voice clip as a Brain Dump master. Called from the capture
  /// transaction, so the flag exists whenever the job does.
  Future<void> markBrainDump(String cardId) => _setSetting(_brainDumpKey(cardId), '1');

  Future<bool> isBrainDump(String cardId) async => await _getSetting(_brainDumpKey(cardId)) != null;

  Future<String?> _getSetting(String key) async =>
      (await (_db.select(_db.settings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _setSetting(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
}
