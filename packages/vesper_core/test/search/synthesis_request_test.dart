import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../contract/contract_support.dart';

/// Spec 04 task 5.2: the request the app builds is the one the endpoint accepts.
void main() {
  late ContractSchemas schemas;
  setUpAll(() => schemas = ContractSchemas.load());

  MemoryCard card(int i, {String? summary, String? text}) => MemoryCard(
    id: 'card_$i',
    createdAt: DateTime.utc(2026, 11, 20, i),
    lastInteractedAt: DateTime.utc(2026, 11, 20, i),
    rawInputs: [if (text != null) RawInput(id: 'r$i', kind: Modality.text, order: 0, text: text)],
    modalities: const [Modality.text],
    digestion: const Digestion(status: DigestionStatus.indexed),
    summary: summary,
    contextStamp: const ContextStamp(
      dayOfWeek: DayOfWeek.mon,
      timeOfDay: '10:00',
      utcOffsetMinutes: 0,
    ),
  );

  SynthesisRequest build(List<MemoryCard> cards, {List<String> Function(MemoryCard)? snippets}) =>
      SynthesisRequest.build(
        question: 'Where should the deposit go?',
        now: DateTime.utc(2026, 11, 30, 14),
        timezone: 'America/Santo_Domingo',
        results: cards,
        titleOf: (c) => 'Title ${c.id}',
        snippetsOf: snippets,
      );

  void expectValid(SynthesisRequest request) {
    final result = schemas.validate('synthesize_request.schema.json', wire(request.toJson()));
    expect(result.isValid, isTrue, reason: result.errors.join('\n'));
  }

  test('numbers the best twelve in rank order and matches the schema', () {
    final request = build([for (var i = 0; i < 20; i++) card(i, text: 'Text $i')]);
    expect(request.cards, hasLength(12));
    expect([for (final c in request.cards) c.ref], [for (var i = 1; i <= 12; i++) i]);
    expect(request.cards.first.id, 'card_0');
    expect(request.refs, {for (var i = 1; i <= 12; i++) i});
    expect(request.idOf(3), 'card_2');
    expect(request.idOf(13), isNull);
    expectValid(request);
  });

  test('summary beats raw text, snippets are cut to three of 400 characters', () {
    final request = build([
      card(1, summary: 'The summary.', text: 'The raw text.'),
      card(2, text: 'Only raw.'),
    ], snippets: (c) => ['a' * 900, 'b', '  ', 'c', 'd']);
    expect(request.cards[0].summary, 'The summary.');
    expect(request.cards[1].summary, 'Only raw.');
    expect(request.cards[0].snippets, ['a' * 400, 'b', 'c']);
    expectValid(request);
  });

  test('over-long fields are cut to the endpoint limits', () {
    final long = 'w' * 3000;
    final request = SynthesisRequest.build(
      question: long,
      now: DateTime.utc(2026, 11, 30),
      timezone: 'UTC',
      results: [card(1, summary: long)],
      titleOf: (_) => long,
    );
    expect(request.question.length, 500);
    expect(request.cards.single.headline.length, 200);
    expect(request.cards.single.summary!.length, 1000);
    expectValid(request);
  });

  test('now carries the user offset, and a zero offset is plain UTC', () {
    final local = SynthesisRequest.build(
      question: 'q',
      now: DateTime.utc(2026, 11, 30, 14),
      timezone: SynthesisRequest.zoneName(const Duration(hours: -4)),
      utcOffset: const Duration(hours: -4),
      results: [card(1, text: 'x')],
      titleOf: (_) => 't',
    );
    expect(local.toJson()['now'], '2026-11-30T10:00:00-04:00');
    expect(local.toJson()['timezone'], 'UTC-04:00');
    expectValid(local);
    expect(
      SynthesisRequest.isoWithOffset(
        DateTime.utc(2026, 1, 2, 3, 4, 5),
        const Duration(hours: 5, minutes: 45),
      ),
      '2026-01-02T08:49:05+05:45',
    );
    expect(SynthesisRequest.zoneName(Duration.zero), 'UTC+00:00');
  });

  test('times are UTC instants without an offset', () {
    final json = build([card(1, text: 'x')]).toJson();
    expect(json['now'], '2026-11-30T14:00:00.000Z');
    expect(((json['cards']! as List).single as Map)['createdAt'], '2026-11-20T01:00:00.000Z');
  });

  test('the answer fixture of the contract passes the validator unchanged', () {
    final fixture = jsonDecode(
      File('../../contracts/fixtures/valid/synthesize_response.two_bullets.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final bullets = fixture['bullets'] as List;
    final refs = {for (final b in bullets) ...((b as Map)['refs'] as List).cast<int>()};
    expect(Citations.validate(fixture, sentRefs: refs), hasLength(bullets.length));
  });
}
