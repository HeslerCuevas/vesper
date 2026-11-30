@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// Spec 04, task 11: the Compile request and the checks on the document that comes back.
void main() {
  configurePbt();

  MemoryCard card(String id, {String? text, String? summary, String? ocr}) => MemoryCard(
    id: id,
    createdAt: DateTime.utc(2026, 11, 20, 17),
    lastInteractedAt: DateTime.utc(2026, 11, 20, 17),
    rawInputs: [
      if (text != null) RawInput(id: '${id}_t', kind: Modality.text, order: 0, text: text),
    ],
    modalities: [Modality.text],
    digestion: const Digestion(status: DigestionStatus.indexed),
    summary: summary,
    ocrText: ocr,
    contextStamp: const ContextStamp(
      dayOfWeek: DayOfWeek.mon,
      timeOfDay: '10:00',
      utcOffsetMinutes: 0,
    ),
  );

  group('the request', () {
    test('numbers the cards from 1 in the order given and caps them at 20', () {
      final selected = [for (var i = 0; i < 25; i++) card('c$i', text: 'Note $i')];
      final request = CompileRequest.build(
        mode: CompileMode.checklist,
        now: DateTime.utc(2026, 11, 30, 13),
        timezone: 'UTC-04:00',
        utcOffset: const Duration(hours: -4),
        selected: selected,
        titleOf: (c) => 'Title ${c.id}',
      );
      expect(request.cards, hasLength(20));
      expect([for (final c in request.cards) c.ref], List.generate(20, (i) => i + 1));
      expect(request.cards.first.id, 'c0');
      expect(request.idOf(3), 'c2');
      expect(request.idOf(21), isNull);
      expect(request.refs, {for (var i = 1; i <= 20; i++) i});
      final json = request.toJson();
      expect(json['mode'], 'checklist');
      expect(json['now'], '2026-11-30T09:00:00-04:00');
      expect((json['cards']! as List).first, containsPair('headline', 'Title c0'));
    });

    test('cuts every field to what the endpoint accepts', () {
      final request = CompileRequest.build(
        mode: CompileMode.outline,
        now: DateTime.utc(2026, 11, 30),
        timezone: 'UTC',
        selected: [
          card('a', text: 'x' * 900, summary: 'y' * 1500, ocr: 'z' * 900),
          card('b', text: 'short'),
        ],
        titleOf: (c) => 't' * 300,
      );
      final a = request.cards.first;
      expect(a.headline.length, 200);
      expect(a.summary!.length, 1000);
      expect(a.snippets, hasLength(2));
      expect(a.snippets.every((s) => s.length <= 400), isTrue);
      expect(request.cards[1].summary, isNull);
    });

    test('the modes have the names on the buttons and on the wire', () {
      expect(
        [for (final m in CompileMode.values) m.label],
        ['Outline', 'Checklist', 'Executive Summary'],
      );
      expect([for (final m in CompileMode.values) m.wire], ['outline', 'checklist', 'summary']);
    });
  });

  group('the document', () {
    final sent = {1, 2, 3};
    String? check(Object? raw) => CompiledDocument.validate(raw, sentRefs: sent);

    test('keeps a document whose citations were all sent', () {
      const doc = '## Plan\n- Pay the deposit [1]\n- Call Carlos [2][3]';
      expect(check({'markdown': doc}), doc);
      expect(check(doc), doc);
    });

    test('removes citations that were not sent, and groups are split', () {
      expect(
        check({'markdown': '- Pay [1, 9]\n- Call Carlos [7]\n- Check [3]'}),
        '- Pay [1]\n- Call Carlos\n- Check [3]',
      );
    });

    test('a checklist marker is not a citation, and nested bullets keep their indent', () {
      expect(
        check(
          '- [ ] Pay the deposit [1]\n- [x] Call Carlos [2]\n  - Ask about the lease  terms [3]',
        ),
        '- [ ] Pay the deposit [1]\n- [x] Call Carlos [2]\n  - Ask about the lease terms [3]',
      );
    });

    test('a document with no valid citation, nothing, or the wrong shape shows nothing', () {
      expect(check({'markdown': '- Pay the deposit\n- Call Carlos'}), isNull);
      expect(check({'markdown': '- Pay [9]\n- Call [8]'}), isNull);
      expect(check({'markdown': '   '}), isNull);
      expect(check({'markdown': 3}), isNull);
      expect(check({'text': '- Pay [1]'}), isNull);
      expect(check(null), isNull);
      expect(check(<Object?>[]), isNull);
      expect(check({'markdown': 'x' * 8001}), isNull);
    });

    test('cited refs come in order of appearance, once each', () {
      expect(CompiledDocument.citedRefs('A [3] B [1, 3] C [2][1]'), [3, 1, 2]);
      expect(CompiledDocument.citedRefs('- [ ] none'), isEmpty);
    });

    final refsArb = list(integer(min: 1, max: 20), minLength: 1, maxLength: 20);
    final markerArb = oneOf([
      integer(min: 0, max: 40).map((n) => '[$n]'),
      list(integer(min: 0, max: 40), minLength: 2, maxLength: 4).map((a) => '[${a.join(', ')}]'),
    ]);
    final docArb = list(
      combine2(
        string(maxLength: 12),
        markerArb,
      ).map((t) => '- ${t.$1.replaceAll(RegExp(r'[\[\]]'), '')} ${t.$2}'),
      maxLength: 10,
    ).map((l) => l.join('\n'));

    property(
      'property: whatever the model writes, the document only cites refs that were sent',
      () {
        forAll(combine2(refsArb, docArb), (t) {
          final (refs, doc) = t;
          final valid = refs.toSet();
          final out = CompiledDocument.validate({'markdown': doc}, sentRefs: valid);
          if (out == null) return;
          expect(CompiledDocument.citedRefs(out).every(valid.contains), isTrue);
          expect(CompiledDocument.citedRefs(out), isNotEmpty);
          expect(out.length, lessThanOrEqualTo(doc.length));
        });
      },
    );
  });
}
