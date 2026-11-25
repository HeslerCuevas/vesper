import 'dart:typed_data';

import 'package:vesper/data/digest/digest_api.dart';
import 'package:vesper_core/vesper_core.dart';

/// A scriptable backend for outbox tests: no network, no timers.
///
/// By default every request succeeds and a polled job is `done` with every requested step
/// `ok`. Flip [offline], [quota] or [failStarts] to make it misbehave, or replace
/// [onPoll] to return anything.
class FakeDigestApi implements DigestApi {
  /// Every call, in order: `presign`, `put`, `start`, `poll`, `embed`.
  final calls = <String>[];

  final presigned = <({String cardId, MediaKind kind, String mime, int sizeBytes})>[];
  final puts = <({UploadTicket ticket, int length})>[];
  final started = <DigestRequest>[];
  final embedTexts = <String>[];
  final polled = <String>[];

  /// Every call throws [DigestApiErrorKind.unreachable].
  bool offline = false;

  /// Every call that spends quota throws [DigestApiErrorKind.quotaExhausted].
  bool quota = false;

  /// A request the server rejects as malformed.
  bool invalid = false;

  /// The next this-many `startDigest` calls fail as unreachable (flaky network).
  int failStarts = 0;

  /// The next this-many `embed` calls fail as unreachable.
  int failEmbeds = 0;

  /// What a poll returns. Defaults to [doneResult] for the request that started the job.
  DigestResult Function(DigestRequest request, int pollNumber)? onPoll;

  /// What `embed` returns. Four dimensions keeps the vectors readable in tests.
  Embedding Function(String text)? onEmbed;

  int _jobs = 0;
  final _requestByJob = <String, DigestRequest>{};
  final _pollCount = <String, int>{};

  int inFlight = 0;
  int maxInFlight = 0;

  /// Adds a tiny await to `startDigest` so concurrent jobs genuinely overlap.
  bool slowStarts = false;

  static const embedModel = 'amazon.titan-embed-text-v2:0';

  void _check({bool spendsQuota = false}) {
    if (offline) throw const DigestApiException(DigestApiErrorKind.unreachable, 'offline');
    if (quota && spendsQuota) {
      throw const DigestApiException(DigestApiErrorKind.quotaExhausted, 'quota exhausted');
    }
  }

  @override
  Future<UploadTicket> presignUpload({
    required String cardId,
    required MediaKind kind,
    required String mime,
    required int sizeBytes,
  }) async {
    calls.add('presign');
    _check(spendsQuota: true);
    presigned.add((cardId: cardId, kind: kind, mime: mime, sizeBytes: sizeBytes));
    return UploadTicket(
      key: 'uploads/$cardId/obj${presigned.length}.bin',
      url: Uri.parse('https://bucket.example/obj${presigned.length}'),
      headers: {'Content-Type': mime},
    );
  }

  @override
  Future<void> putObject(UploadTicket ticket, Uint8List bytes) async {
    calls.add('put');
    _check();
    puts.add((ticket: ticket, length: bytes.lengthInBytes));
  }

  @override
  Future<DigestAccepted> startDigest(DigestRequest request) async {
    calls.add('start');
    inFlight++;
    if (inFlight > maxInFlight) maxInFlight = inFlight;
    try {
      if (slowStarts) await Future<void>.delayed(const Duration(milliseconds: 25));
      _check(spendsQuota: true);
      if (invalid) {
        throw const DigestApiException(DigestApiErrorKind.invalidRequest, 'bad request');
      }
      if (failStarts > 0) {
        failStarts--;
        throw const DigestApiException(DigestApiErrorKind.unreachable, 'flaky');
      }
      started.add(request);
      final jobId = 'job${++_jobs}';
      _requestByJob[jobId] = request;
      return DigestAccepted(jobId: jobId, status: JobStatus.queued, deduplicated: false);
    } finally {
      inFlight--;
    }
  }

  @override
  Future<DigestResult> pollDigest(String jobId) async {
    calls.add('poll');
    _check();
    polled.add(jobId);
    final request = _requestByJob[jobId];
    if (request == null) {
      throw const DigestApiException(DigestApiErrorKind.notFound, 'no such job');
    }
    final n = _pollCount.update(jobId, (v) => v + 1, ifAbsent: () => 1);
    return (onPoll ?? (r, _) => doneResult(r, jobId: jobId))(request, n);
  }

  @override
  Future<Embedding> embed(String text) async {
    calls.add('embed');
    _check(spendsQuota: true);
    if (failEmbeds > 0) {
      failEmbeds--;
      throw const DigestApiException(DigestApiErrorKind.unreachable, 'flaky embed');
    }
    embedTexts.add(text);
    return (onEmbed ?? defaultEmbed)(text);
  }

  static Embedding defaultEmbed(String text) =>
      const Embedding(model: embedModel, dims: 4, vector: [1.0, 0.0, 0.0, 0.0]);

  /// A finished job for [request]: every requested step `ok`, plus a headline and summary.
  static DigestResult doneResult(
    DigestRequest request, {
    String jobId = 'job1',
    String headline = 'A tidy headline',
    String summary = 'A short summary.',
    Map<DigestStep, StepStatus> overrides = const {},
    List<ExtractedAction>? actions,
  }) {
    final steps = {for (final s in request.steps) s: StepStatus.ok, ...overrides};
    return DigestResult(
      jobId: jobId,
      cardId: request.cardId,
      status: JobStatus.done,
      steps: steps,
      headline: headline,
      summary: summary,
      topicTags: const ['alpha', 'beta'],
      actionItems: actions,
      embedding: const Embedding(model: embedModel, dims: 4, vector: [0.0, 1.0, 0.0, 0.0]),
    );
  }
}
