import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:vesper_core/vesper_core.dart';

/// Why an answer could not be had. The answer card hides itself on any of them: a question
/// asked of the vault never shows an error (spec 04, Requirement 6.5).
class SynthesizeException implements Exception {
  const SynthesizeException(this.message);

  final String message;

  @override
  String toString() => 'SynthesizeException: $message';
}

/// `POST /v1/synthesize`, behind an interface so tests need no network.
abstract class SynthesizeApi {
  /// The validated bullets of an answer to [request]: only refs that [request] sent, never
  /// more than six, never empty. Throws [SynthesizeException] when there is no answer.
  Future<List<AnswerBullet>> synthesize(SynthesisRequest request);
}

class HttpSynthesizeApi implements SynthesizeApi {
  HttpSynthesizeApi({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 25),
  }) : baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  @override
  Future<List<AnswerBullet>> synthesize(SynthesisRequest request) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$baseUrl/v1/synthesize'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(request.toJson()),
          )
          .timeout(timeout);
    } on Exception catch (e) {
      throw SynthesizeException('Request failed: $e');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SynthesizeException('HTTP ${response.statusCode}');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const SynthesizeException('Response was not JSON.');
    }
    // The server already checked it, and so does the client: the model is never trusted.
    final bullets = Citations.validate(decoded, sentRefs: request.refs);
    if (bullets.isEmpty) throw const SynthesizeException('No usable bullet.');
    return bullets;
  }
}
