import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:vesper_core/vesper_core.dart';

/// Why a document could not be had. The result sheet shows a quiet message and a Retry button;
/// the selection is never lost (spec 04, Requirement 9, design "Error handling").
class CompileException implements Exception {
  const CompileException(this.message, {this.retryable = true});

  /// What the user may read.
  final String message;

  /// Whether the same request may work later.
  final bool retryable;

  @override
  String toString() => 'CompileException: $message';
}

/// `POST /v1/compile`, behind an interface so tests need no network.
abstract class CompileApi {
  /// The validated Markdown of [request]: it only cites refs that [request] sent, and it is
  /// never empty. Throws [CompileException] when there is no document.
  Future<String> compile(CompileRequest request);
}

class HttpCompileApi implements CompileApi {
  HttpCompileApi({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 28),
  }) : baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  @override
  Future<String> compile(CompileRequest request) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$baseUrl/v1/compile'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(request.toJson()),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const CompileException('Compiling took too long.');
    } on Exception {
      throw const CompileException('Compile could not reach Vesper. Check the connection.');
    }
    if (response.statusCode == 429) {
      throw const CompileException('Compile has reached its limit for today.', retryable: false);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const CompileException('These memories could not be compiled just now.');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const CompileException('The answer was not readable.');
    }
    // The server already checked it, and so does the client: the model is never trusted.
    final markdown = CompiledDocument.validate(decoded, sentRefs: request.refs);
    if (markdown == null) throw const CompileException('The answer cited nothing to check.');
    return markdown;
  }
}
