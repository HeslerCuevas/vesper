import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:vesper_core/vesper_core.dart';

/// Why the service could not propose steps. The splitter then offers the local template,
/// labeled "Suggested" (spec 05, "Error handling").
class MicroStepsException implements Exception {
  const MicroStepsException(this.message);

  final String message;

  @override
  String toString() => 'MicroStepsException: $message';
}

/// `POST /v1/compile` with `mode: "microsteps"`, behind an interface so tests need no network.
abstract class MicroStepsApi {
  /// 3 to 5 starter steps for the goal [title], verb first, in the order to do them. Throws
  /// [MicroStepsException] when the service has none.
  Future<List<String>> propose({
    required String title,
    String contextSnippet = '',
    required DateTime now,
  });
}

class HttpMicroStepsApi implements MicroStepsApi {
  HttpMicroStepsApi({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  @override
  Future<List<String>> propose({
    required String title,
    String contextSnippet = '',
    required DateTime now,
  }) async {
    final offset = now.timeZoneOffset;
    final snippet = contextSnippet.trim();
    final body = {
      'mode': 'microsteps',
      'now': SynthesisRequest.isoWithOffset(now, offset),
      'timezone': SynthesisRequest.zoneName(offset),
      'goal': {
        'title': _clip(title.trim(), 200),
        if (snippet.isNotEmpty) 'contextSnippet': _clip(snippet, 400),
      },
    };
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$baseUrl/v1/compile'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const MicroStepsException('Suggesting steps took too long.');
    } on Exception {
      throw const MicroStepsException('Vesper could not be reached.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const MicroStepsException('Steps could not be suggested just now.');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const MicroStepsException('The answer was not readable.');
    }
    // The server already checked it, and so does the client: the model is never trusted.
    final steps = validate(decoded);
    if (steps == null) throw const MicroStepsException('The suggested steps were not usable.');
    return steps;
  }

  /// The step titles of a `{steps: [{title}]}` body, trimmed, or null when the body is not
  /// 3 to 5 non-empty titles of at most 140 characters without duplicates.
  static List<String>? validate(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final steps = raw['steps'];
    if (steps is! List<Object?> || steps.length < 3 || steps.length > AddMicroSteps.maxSteps) {
      return null;
    }
    final titles = <String>[];
    final seen = <String>{};
    for (final step in steps) {
      final title = step is Map<String, Object?> ? step['title'] : null;
      if (title is! String) return null;
      final clean = title.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (clean.isEmpty || clean.length > LocalMicroSteps.maxTitleLength) return null;
      if (!seen.add(clean.toLowerCase())) return null;
      titles.add(clean);
    }
    return titles;
  }

  static String _clip(String text, int max) => text.length <= max ? text : text.substring(0, max);
}
