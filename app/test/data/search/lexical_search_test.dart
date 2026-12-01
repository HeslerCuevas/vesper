import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/search/fts_query.dart';
import 'package:vesper/data/search/lexical_search.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../support/card_factory.dart';

/// Spec 04 task 2.1: FTS5 with sanitized prefix terms, bm25 weights, hard filters in SQL,
/// snippet and source column.
void main() {
  late VesperDatabase db;
  late CardRepository repo;
  late LexicalSearch search;
  final now = DateTime.utc(2026, 11, 30, 14);
  const parser = QueryParser(vocabulary: QueryVocabulary(people: [KnownPerson('Carlos')]));
  QueryPlan plan(String q) => parser.parse(q, now: now, utcOffset: const Duration(hours: -4));

  setUp(() {
    db = VesperDatabase(NativeDatabase.memory());
    repo = CardRepository(db, MediaStore(db));
    search = LexicalSearch(db);
  });
  tearDown(() => db.close());

  MemoryCard card(
    String id, {
    String? headline,
    String? text,
    DateTime? at,
    List<TranscriptSegment>? transcript,
    String? ocr,
    List<String> tags = const [],
    List<Entity> entities = const [],
    bool voice = false,
  }) => makeCard(
    id,
    createdAt: at ?? DateTime.utc(2026, 11, 20, 15),
    headline: headline,
    text: text,
    voice: voice,
  ).copyWith(transcriptSegments: transcript, ocrText: ocr, topicTags: tags, entities: entities);

  group('FtsQuery', () {
    test('quotes every token as a prefix, joined by OR', () {
      expect(FtsQuery.anyPrefix(['pricing', 'models']), '"pricing"* OR "models"*');
    });

    test('operators and punctuation become plain words', () {
      expect(FtsQuery.anyPrefix(['AND', 'or', 'NOT']), '"and"* OR "or"* OR "not"*');
      expect(
        FtsQuery.anyPrefix(["what's", '"quoted"', 'a-b', 'x:y', 'who?']),
        '"what"* OR "s"* OR "quoted"* OR "a"* OR "b"* OR "x"* OR "y"* OR "who"*',
      );
    });

    test('nothing searchable gives null', () {
      expect(FtsQuery.anyPrefix(['?!', '"', '*', '()']), isNull);
      expect(FtsQuery.build(), isNull);
    });

    test('a person is a phrase, with the first name as an alternative', () {
      expect(FtsQuery.person('Carlos'), '"carlos"');
      expect(FtsQuery.person('Carlos Mendez'), '("carlos mendez" OR "carlos")');
      expect(FtsQuery.build(terms: ['gym'], people: ['Carlos']), '"carlos" AND ("gym"*)');
    });

    test('very long input is cut', () {
      final long = 'x' * 500;
      expect(FtsQuery.anyPrefix([long])!.length, lessThan(100));
      expect(
        FtsQuery.anyPrefix(List.generate(100, (i) => 'w$i'))!.split(' OR ').length,
        FtsQuery.maxTerms,
      );
    });
  });

  group('hostile queries never raise a syntax error', () {
    final inputs = [
      'what? when? where?',
      "don't stop",
      '"unbalanced',
      'a-b c:d',
      'AND',
      'OR',
      'NOT',
      'NEAR(a b)',
      'cats AND dogs OR birds NOT fish',
      '*',
      '(a OR b',
      '^start',
      'col:value',
      '日本語 café ☕',
      "'; DROP TABLE cards; --",
      r'\ / | ~ ` ! @ # % & = + [ ] { } < >',
    ];
    for (final q in inputs) {
      test('"$q"', () async {
        await repo.upsert(card('a', headline: 'Cats and dogs', text: 'and or not what stop don'));
        await expectLater(search.search(plan(q)), completes);
        await expectLater(
          search.search(QueryPlan(terms: FtsQuery.tokens(q), original: q)),
          completes,
        );
      });
    }

    test('operators are searched as words', () async {
      await repo.upsert(card('w', text: 'Salt and pepper'));
      await repo.upsert(card('x', text: 'Nothing relevant'));
      final hits = await search.search(const QueryPlan(terms: ['and']));
      expect(hits.map((h) => h.cardId), ['w']);
    });
  });

  group('ranking', () {
    test('prefix terms match word starts', () async {
      await repo.upsert(card('a', text: 'Notes about pricing models for the app'));
      expect((await search.search(plan('pric'))).map((h) => h.cardId), ['a']);
      expect(await search.search(plan('ricing')), isEmpty);
    });

    test('a headline hit outranks a body hit (bm25 weights)', () async {
      await repo.upsert(
        card('body', headline: 'Weekend plans', text: 'We talked about pricing for an hour'),
      );
      await repo.upsert(
        card('head', headline: 'Pricing models', text: 'Weekend plans and errands'),
      );
      final hits = await search.search(plan('pricing'));
      expect(hits.map((h) => h.cardId), ['head', 'body']);
      expect(hits.first.score, greaterThan(hits.last.score));
    });

    test('a card matching more terms ranks higher than one matching one', () async {
      await repo.upsert(card('one', text: 'pricing only'));
      await repo.upsert(card('two', text: 'pricing models and tiers'));
      final hits = await search.search(plan('pricing models'));
      expect(hits.first.cardId, 'two');
      expect(hits.map((h) => h.cardId), containsAll(['one', 'two']));
    });

    test('limit is honored', () async {
      for (var i = 0; i < 12; i++) {
        await repo.upsert(card('c$i', text: 'pricing idea number $i'));
      }
      expect(await search.search(plan('pricing'), limit: 5), hasLength(5));
    });

    test('a plan with no text and no person searches nothing', () async {
      await repo.upsert(card('a', text: 'anything'));
      expect(LexicalSearch.canSearch(plan('yesterday')), isFalse);
      expect(await search.search(plan('yesterday')), isEmpty);
    });
  });

  group('hard filters in SQL', () {
    test('time range', () async {
      await repo.upsert(card('old', text: 'pricing', at: DateTime.utc(2026, 5, 1)));
      await repo.upsert(card('new', text: 'pricing', at: DateTime.utc(2026, 11, 29, 20)));
      final hits = await search.search(plan('pricing yesterday'));
      expect(hits.map((h) => h.cardId), ['new']);
    });

    test('modality, from raw inputs and from the modalities column', () async {
      await repo.upsert(card('text', text: 'pricing talk'));
      final voice = card('voice', text: 'pricing talk', voice: true);
      await repo.upsert(voice);
      final hits = await search.search(plan('voice notes pricing'));
      expect(hits.map((h) => h.cardId), ['voice']);
    });

    test('a person must be mentioned, with or without other terms', () async {
      await repo.upsert(card('c', text: 'Lunch with Carlos on Friday'));
      await repo.upsert(card('d', text: 'Lunch with Dario on Friday'));
      expect((await search.search(plan('lunch Carlos'))).map((h) => h.cardId), ['c']);
      expect((await search.search(plan('Carlos'))).map((h) => h.cardId), ['c']);
    });

    test('SQL filters agree with the in-memory HardFilters', () async {
      final cards = [
        card('1', text: 'pricing and Carlos', at: DateTime.utc(2026, 11, 29, 20), voice: true),
        card('2', text: 'pricing and Carlos', at: DateTime.utc(2026, 11, 29, 21)),
        card('3', text: 'pricing', at: DateTime.utc(2026, 11, 29, 22), voice: true),
        card('4', text: 'pricing and Carlos', at: DateTime.utc(2026, 11, 1), voice: true),
      ];
      for (final c in cards) {
        await repo.upsert(c);
      }
      final p = plan('voice notes about pricing with Carlos yesterday');
      final sql = (await search.search(p)).map((h) => h.cardId).toSet();
      final dart = HardFilters.filter(cards, p).map((c) => c.id).toSet();
      expect(sql, dart);
      expect(sql, {'1'});
    });
  });

  group('snippet and source column', () {
    test('a transcript match reports the transcript and marks the words', () async {
      await repo.upsert(
        card(
          'v',
          voice: true,
          text: null,
          headline: 'Standup',
          transcript: const [
            TranscriptSegment(text: 'We start with the weather report', startSec: 0, endSec: 5),
            TranscriptSegment(
              text: 'then the invoice for the printer arrives',
              startSec: 5,
              endSec: 11,
            ),
          ],
        ),
      );
      final hit = (await search.search(plan('printer'))).single;
      expect(hit.field, MatchField.transcript);
      expect(hit.fields, {MatchField.transcript});
      expect(hit.snippet.hasMatch, isTrue);
      final marked = hit.snippet.spans.map((s) => s.slice(hit.snippet.text)).toList();
      expect(marked, ['printer']);
    });

    test('OCR and body are distinguished, and OCR comes before body', () async {
      await repo.upsert(
        card('o', text: 'a plain note', ocr: 'TOTAL 42.10 receipt from the bakery'),
      );
      final hit = (await search.search(plan('bakery'))).single;
      expect(hit.field, MatchField.ocr);

      await repo.upsert(card('b', text: 'the bakery opens at six'));
      final hits = await search.search(plan('bakery'));
      expect(hits.firstWhere((h) => h.cardId == 'b').field, MatchField.body);
    });

    test('a headline-only match has no snippet field but is reported', () async {
      await repo.upsert(card('h', headline: 'Zanzibar trip', text: 'dates to decide'));
      final hit = (await search.search(plan('zanzibar'))).single;
      expect(hit.fields, {MatchField.headline});
      expect(hit.field, MatchField.headline);
    });

    test('tags and entities are matched', () async {
      await repo.upsert(
        card(
          't',
          text: 'quiet',
          tags: const ['sourdough'],
          entities: const [Entity(type: EntityType.place, name: 'Lisbon')],
        ),
      );
      expect((await search.search(plan('sourdough'))).single.fields, {MatchField.tags});
      expect((await search.search(plan('lisbon'))).single.fields, {MatchField.entities});
    });
  });

  group('MarkedText', () {
    test('parses markers into spans over the plain text', () {
      final m = MarkedText.parse(
        'a ${MarkedText.open}foo${MarkedText.close} b '
        '${MarkedText.open}bar${MarkedText.close}',
      );
      expect(m.text, 'a foo b bar');
      expect(m.spans, [const CharSpan(2, 5), const CharSpan(8, 11)]);
    });

    test('empty and unmarked text', () {
      expect(MarkedText.parse('').hasMatch, isFalse);
      expect(MarkedText.parse('plain').text, 'plain');
    });
  });
}
