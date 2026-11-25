import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:vesper_core/vesper_core.dart';

/// Why a call to the backend did not succeed. The worker decides what to do from the
/// [kind], never from a status code (spec 02 design, Error handling).
enum DigestApiErrorKind {
  /// No answer: offline, DNS, timeout, a dropped connection, CORS, or a 5xx. Retry later.
  unreachable,

  /// `429 quota_exhausted`: stop calling the backend and digest locally.
  quotaExhausted,

  /// `400`: the request is wrong. Retrying cannot help.
  invalidRequest,

  /// `404`: the job expired on the server. Start it again.
  notFound,
}

class DigestApiException implements Exception {
  const DigestApiException(this.kind, this.message, {this.retryAfter});

  final DigestApiErrorKind kind;
  final String message;

  /// The server's `retryAfterSec`, when it sent one.
  final Duration? retryAfter;

  @override
  String toString() => 'DigestApiException(${kind.name}): $message';
}

/// A presigned PUT for one object (`POST /v1/uploads` response).
class UploadTicket {
  const UploadTicket({required this.key, required this.url, required this.headers});

  final String key;
  final Uri url;
  final Map<String, String> headers;
}

/// `POST /v1/digest` response (202).
class DigestAccepted {
  const DigestAccepted({required this.jobId, required this.status, required this.deduplicated});

  final String jobId;
  final JobStatus status;
  final bool deduplicated;
}

/// The backend as the outbox sees it. Behind an interface so worker tests use a fake.
abstract class DigestApi {
  /// Asks for a presigned PUT. [mime] must already be normalized (no `;codecs=`).
  Future<UploadTicket> presignUpload({
    required String cardId,
    required MediaKind kind,
    required String mime,
    required int sizeBytes,
  });

  /// PUTs exactly [bytes] with exactly the ticket's headers.
  Future<void> putObject(UploadTicket ticket, Uint8List bytes);

  Future<DigestAccepted> startDigest(DigestRequest request);

  Future<DigestResult> pollDigest(String jobId);

  /// A 512-d Titan V2 embedding. [text] must contain a non-whitespace character.
  Future<Embedding> embed(String text);
}

/// The real HTTP client. [baseUrl] has no trailing slash (a stray one is tolerated).
class HttpDigestApi implements DigestApi {
  HttpDigestApi({
    required String baseUrl,
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 15),
    this.uploadTimeout = const Duration(seconds: 90),
  }) : baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration requestTimeout;
  final Duration uploadTimeout;

  static const _json = {'content-type': 'application/json'};

  @override
  Future<UploadTicket> presignUpload({
    required String cardId,
    required MediaKind kind,
    required String mime,
    required int sizeBytes,
  }) async {
    final body = await _postJson('/v1/uploads', {
      'cardId': cardId,
      'kind': kind.name,
      'mime': mime,
      'sizeBytes': sizeBytes,
    });
    final key = body['key'];
    final url = body['url'];
    final headers = body['headers'];
    if (key is! String || url is! String || headers is! Map) {
      throw const DigestApiException(DigestApiErrorKind.unreachable, 'Malformed upload response.');
    }
    return UploadTicket(
      key: key,
      url: Uri.parse(url),
      headers: {for (final e in headers.entries) '${e.key}': '${e.value}'},
    );
  }

  @override
  Future<void> putObject(UploadTicket ticket, Uint8List bytes) async {
    final http.Response response;
    try {
      response = await _client
          .put(ticket.url, headers: ticket.headers, body: bytes)
          .timeout(uploadTimeout);
    } on Exception catch (e) {
      throw DigestApiException(DigestApiErrorKind.unreachable, 'Upload failed: $e');
    }
    // An expired or refused URL is retried with a fresh presign, so every failure here is
    // "unreachable" in the sense of "try again later".
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DigestApiException(
        DigestApiErrorKind.unreachable,
        'Upload refused (${response.statusCode}).',
      );
    }
  }

  @override
  Future<DigestAccepted> startDigest(DigestRequest request) async {
    final body = await _postJson('/v1/digest', request.toJson());
    final jobId = body['jobId'];
    final status = JobStatus.values.where((s) => s.name == body['status']).firstOrNull;
    if (jobId is! String || status == null) {
      throw const DigestApiException(DigestApiErrorKind.unreachable, 'Malformed digest response.');
    }
    return DigestAccepted(
      jobId: jobId,
      status: status,
      deduplicated: body['deduplicated'] == true,
    );
  }

  @override
  Future<DigestResult> pollDigest(String jobId) async {
    final body = await _send(
      () => _client.get(Uri.parse('$baseUrl/v1/digest/${Uri.encodeComponent(jobId)}')),
    );
    try {
      return DigestResult.fromJson(body);
    } on Object catch (e) {
      throw DigestApiException(DigestApiErrorKind.unreachable, 'Malformed digest result: $e');
    }
  }

  @override
  Future<Embedding> embed(String text) async {
    final body = await _postJson('/v1/embed', {'text': text});
    try {
      return Embedding.fromJson(body['embedding'] as Map<String, dynamic>);
    } on Object catch (e) {
      throw DigestApiException(DigestApiErrorKind.unreachable, 'Malformed embedding: $e');
    }
  }

  Future<Map<String, dynamic>> _postJson(String path, Map<String, Object?> body) =>
      _send(() => _client.post(Uri.parse('$baseUrl$path'), headers: _json, body: jsonEncode(body)));

  /// Sends a request and returns its JSON object, mapping every failure to a
  /// [DigestApiException].
  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(requestTimeout);
    } on Exception catch (e) {
      // SocketException, ClientException, TimeoutException, TLS and CORS failures.
      throw DigestApiException(DigestApiErrorKind.unreachable, 'Request failed: $e');
    }

    final decoded = _tryDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded == null) {
        throw const DigestApiException(DigestApiErrorKind.unreachable, 'Response was not JSON.');
      }
      return decoded;
    }

    final code = decoded?['code'];
    final message = decoded?['message'] is String
        ? decoded!['message'] as String
        : 'HTTP ${response.statusCode}';
    final retryAfter = decoded?['retryAfterSec'];
    if (response.statusCode == 429 || code == 'quota_exhausted') {
      throw DigestApiException(
        DigestApiErrorKind.quotaExhausted,
        message,
        retryAfter: retryAfter is int ? Duration(seconds: retryAfter) : null,
      );
    }
    if (response.statusCode == 404) throw DigestApiException(DigestApiErrorKind.notFound, message);
    if (response.statusCode >= 400 && response.statusCode < 500) {
      throw DigestApiException(DigestApiErrorKind.invalidRequest, message);
    }
    throw DigestApiException(DigestApiErrorKind.unreachable, message);
  }

  static Map<String, dynamic>? _tryDecode(String body) {
    try {
      final json = jsonDecode(body);
      return json is Map<String, dynamic> ? json : null;
    } on FormatException {
      return null;
    }
  }
}
