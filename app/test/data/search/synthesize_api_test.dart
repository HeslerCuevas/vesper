import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vesper/data/search/synthesize_api.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 04 task 5.1/5.2, client side: the HTTP call and its guard against what comes back.
void main() {
  final request = SynthesisRequest(
    question: 'Where does the deposit go?',
    now: DateTime.utc(2026, 11, 30, 14),
    timezone: 'UTC',
    cards: [
      SynthesisCardInput(
        ref: 1,
        id: 'a',
        headline: 'Deposit',
        snippets: const [],
        createdAt: DateTime.utc(2026, 11, 20),
      ),
      SynthesisCardInput(
        ref: 2,
        id: 'b',
        headline: 'Lease',
        snippets: const [],
        createdAt: DateTime.utc(2026, 11, 12),
      ),
    ],
  );

  HttpSynthesizeApi api(http.Client client) =>
      HttpSynthesizeApi(baseUrl: 'https://api.example.test/', client: client);

  http.Response ok(Object body) =>
      http.Response(jsonEncode(body), 200, headers: const {'content-type': 'application/json'});

  test('posts the request as JSON to /v1/synthesize', () async {
    late http.Request seen;
    final result = await api(
      MockClient((r) async {
        seen = r;
        return ok({
          'bullets': [
            {
              'text': 'By transfer.',
              'refs': [1],
            },
          ],
        });
      }),
    ).synthesize(request);
    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'https://api.example.test/v1/synthesize');
    expect(seen.headers['content-type'], contains('application/json'));
    final sent = jsonDecode(seen.body) as Map<String, dynamic>;
    expect(sent['question'], 'Where does the deposit go?');
    expect((sent['cards'] as List).length, 2);
    expect(result, [
      const AnswerBullet('By transfer.', [1]),
    ]);
  });

  test('refs the request did not send are removed from what the server answered', () async {
    final result = await api(
      MockClient(
        (r) async => ok({
          'bullets': [
            {
              'text': 'Mixed.',
              'refs': [1, 7],
            },
            {
              'text': 'Invented.',
              'refs': [8],
            },
          ],
        }),
      ),
    ).synthesize(request);
    expect(result, [
      const AnswerBullet('Mixed.', [1]),
    ]);
  });

  test('every failure is a SynthesizeException', () async {
    final failures = <http.Client>[
      MockClient((r) async => http.Response('{"code":"synthesis_unavailable"}', 502)),
      MockClient((r) async => http.Response('{"code":"quota_exhausted"}', 429)),
      MockClient((r) async => http.Response('not json', 200)),
      MockClient((r) async => ok({'bullets': <Object?>[]})),
      MockClient(
        (r) async => ok({
          'bullets': [
            {
              'text': 'x',
              'refs': [9],
            },
          ],
        }),
      ),
      MockClient((r) async => throw http.ClientException('offline')),
    ];
    for (final client in failures) {
      await expectLater(api(client).synthesize(request), throwsA(isA<SynthesizeException>()));
    }
  });

  test('a slow server times out as a SynthesizeException', () async {
    final slow = HttpSynthesizeApi(
      baseUrl: 'https://api.example.test',
      timeout: const Duration(milliseconds: 30),
      client: MockClient((r) => Completer<http.Response>().future),
    );
    await expectLater(slow.synthesize(request), throwsA(isA<SynthesizeException>()));
  });
}
