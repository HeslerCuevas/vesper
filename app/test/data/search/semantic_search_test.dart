import 'dart:async';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/search/embedding_index.dart';
import 'package:vesper/data/search/embedding_matrix.dart';
import 'package:vesper/data/search/semantic_search.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../support/card_factory.dart';

/// Spec 04 task 2.2: the contiguous embedding matrix, its sync with the database, and the
/// semantic search with its memo, timeout and silent fallback.
void main() {
  const model = 'test-model';

  Embedding emb(List<double> v, {String m = model}) =>
      Embedding(model: m, dims: v.length, vector: v);

  group('EmbeddingMatrix', () {
    test('normalizes on the way in, so cosine is a dot product', () {
      final m = EmbeddingMatrix(3)
        ..put('a', [3, 0, 0])
        ..put('b', [1, 1, 0]);
      final hits = m.topK([10, 0, 0]);
      expect(hits.map((h) => h.cardId), ['a', 'b']);
      expect(hits[0].similarity, closeTo(1, 1e-6));
      expect(hits[1].similarity, closeTo(1 / math.sqrt(2), 1e-6));
    });

    test('put replaces, remove swaps the last row in, and ids stay consistent', () {
      final m = EmbeddingMatrix(2, initialRows: 1)
        ..put('a', [1, 0])
        ..put('b', [0, 1])
        ..put('c', [1, 1]);
      expect(m.length, 3);
      expect(m.remove('a'), isTrue);
      expect(m.remove('a'), isFalse);
      expect(m.ids.toSet(), {'b', 'c'});
      expect(m.topK([0, 1]).first.cardId, 'b');
      m.put('b', [1, 0]);
      expect(m.topK([1, 0]).first.cardId, 'b');
      expect(m.length, 2);
    });

    test('grows past its first allocation', () {
      final m = EmbeddingMatrix(4, initialRows: 2);
      for (var i = 0; i < 100; i++) {
        m.put('c$i', [i + 1.0, 1, 1, 1]);
      }
      expect(m.length, 100);
      expect(m.vectorOf('c99'), isNotNull);
    });

    test('unusable vectors are dropped, and drop an older vector of the same card', () {
      final m = EmbeddingMatrix(2)..put('a', [1, 0]);
      expect(m.put('a', [0, 0]), isFalse);
      expect(m.contains('a'), isFalse);
      expect(m.put('b', [1, 2, 3]), isFalse);
      expect(m.put('c', [double.nan, 1]), isFalse);
      expect(m.length, 0);
      expect(m.topK([0, 0]), isEmpty);
      expect(m.topK([1, 0, 0]), isEmpty);
    });

    test('topK honors k, minSimilarity and accept, and breaks ties by id', () {
      final m = EmbeddingMatrix(2)
        ..put('b', [1, 0])
        ..put('a', [1, 0])
        ..put('c', [0, 1])
        ..put('d', [-1, 0]);
      expect(m.topK([1, 0], k: 2).map((h) => h.cardId), ['a', 'b']);
      expect(m.topK([1, 0], minSimilarity: 0.5).map((h) => h.cardId), ['a', 'b']);
      expect(m.topK([1, 0], accept: (id) => id != 'a').map((h) => h.cardId), ['b', 'c']);
      expect(m.topK([1, 0], minSimilarity: -1).map((h) => h.cardId), ['a', 'b', 'c', 'd']);
    });

    test('random inserts, replacements and removals match a plain map', () {
      final random = math.Random(7);
      final m = EmbeddingMatrix(8, initialRows: 2);
      final model = <String, List<double>>{};
      for (var step = 0; step < 600; step++) {
        final id = 'c${random.nextInt(40)}';
        if (random.nextInt(3) == 0) {
          expect(m.remove(id), model.remove(id) != null);
        } else {
          final v = List<double>.generate(8, (_) => random.nextDouble() - 0.5);
          m.put(id, v);
          model[id] = v;
        }
      }
      expect(m.ids.toSet(), model.keys.toSet());
      for (final entry in model.entries) {
        final v = m.vectorOf(entry.key)!;
        final norm = math.sqrt(entry.value.fold(0.0, (s, x) => s + x * x));
        for (var i = 0; i < 8; i++) {
          expect(v[i], closeTo(entry.value[i] / norm, 1e-6));
        }
      }
    });

    test('a 1,000 x 512 scan is fast', () {
      final random = math.Random(3);
      final m = EmbeddingMatrix(512, initialRows: 1000);
      for (var i = 0; i < 1000; i++) {
        m.put('c$i', List<double>.generate(512, (_) => random.nextDouble() - 0.5));
      }
      final q = List<double>.generate(512, (_) => random.nextDouble() - 0.5);
      m.topK(q); // warm up
      final sw = Stopwatch()..start();
      for (var i = 0; i < 20; i++) {
        m.topK(q);
      }
      final perScan = sw.elapsedMicroseconds / 20 / 1000;
      // ignore: avoid_print
      print('1,000 x 512 topK scan: ${perScan.toStringAsFixed(2)} ms');
      expect(perScan, lessThan(50));
    });
  });

  group('EmbeddingIndex', () {
    late VesperDatabase db;
    late CardRepository repo;
    late EmbeddingIndex index;

    setUp(() {
      db = VesperDatabase(NativeDatabase.memory());
      repo = CardRepository(db, MediaStore(db));
      index = EmbeddingIndex(db);
    });
    tearDown(() async {
      await index.dispose();
      await db.close();
    });

    Future<void> store(String id, List<double> v, {String m = model}) async {
      final card = makeCard(id, createdAt: DateTime.utc(2026, 11, 1), text: 'card $id');
      await repo.upsert(card.copyWith(embedding: emb(v, m: m)));
    }

    Future<List<String>> top(List<double> q) async => (await index.matrixFor(
      model,
      q.length,
    )).topK(q, minSimilarity: 0.01).map((h) => h.cardId).toList();

    test('loads one space and ignores vectors of another model or size', () async {
      await store('a', [1, 0, 0]);
      await store('b', [0, 1, 0]);
      await store('other', [1, 0, 0], m: 'hash');
      await store('wide', [1, 0, 0, 0]);
      expect(await top([1, 0, 0]), ['a']);
      expect((await index.matrixFor(model, 3)).ids.toSet(), {'a', 'b'});
    });

    test('stays in sync on insert, re-digestion and deletion', () async {
      await store('a', [1, 0, 0]);
      expect(await top([1, 0, 0]), ['a']);

      await store('b', [1, 0.1, 0]);
      await pumpEventQueue();
      expect(await top([1, 0, 0]), ['a', 'b']);

      // Re-digestion replaces the vector of an existing card.
      await store('a', [0, 0, 1]);
      await pumpEventQueue();
      expect(await top([0, 0, 1]), ['a']);

      // An expiry deletes the card and its embedding by cascade.
      final card = makeCard(
        'gone',
        createdAt: DateTime.utc(2026, 11, 1),
        text: 'x',
        expiresAt: DateTime.utc(2026, 11, 2),
      ).copyWith(embedding: emb([0, 1, 0]));
      await repo.upsert(card);
      await pumpEventQueue();
      expect(await top([0, 1, 0]), contains('gone'));
      await repo.deleteExpiredCard('gone', DateTime.utc(2026, 11, 3));
      await pumpEventQueue();
      expect(await top([0, 1, 0]), isNot(contains('gone')));
    });

    test('a second space is loaded on demand', () async {
      await store('a', [1, 0, 0]);
      await store('h', [1, 0], m: 'hash');
      expect(index.sizeOf('hash', 2), 0);
      final hash = await index.matrixFor('hash', 2);
      expect(hash.ids, ['h']);
      expect(index.sizeOf(model, 3), 0);
    });
  });

  group('SemanticSearch', () {
    late VesperDatabase db;
    late CardRepository repo;
    late EmbeddingIndex index;

    setUp(() async {
      db = VesperDatabase(NativeDatabase.memory());
      repo = CardRepository(db, MediaStore(db));
      index = EmbeddingIndex(db);
      for (final (id, v) in [
        ('near', [1.0, 0.1, 0.0]),
        ('mid', [0.5, 0.5, 0.0]),
        ('far', [0.0, 0.0, 1.0]),
      ]) {
        final card = makeCard(id, createdAt: DateTime.utc(2026, 11, 1), text: 'card $id');
        await repo.upsert(card.copyWith(embedding: emb(v)));
      }
    });
    tearDown(() async {
      await index.dispose();
      await db.close();
    });

    test('ranks by cosine and drops noise below the threshold', () async {
      final s = SemanticSearch(index: index, embedder: (_) async => emb([1, 0, 0]));
      final hits = (await s.search('anything'))!;
      expect(hits.map((h) => h.cardId), ['near', 'mid']);
      expect(hits.first.similarity, greaterThan(hits.last.similarity));
    });

    test('accept removes cards before they take a slot', () async {
      final s = SemanticSearch(index: index, embedder: (_) async => emb([1, 0, 0]), limit: 1);
      final hits = (await s.search('x', accept: (id) => id != 'near'))!;
      expect(hits.map((h) => h.cardId), ['mid']);
    });

    test('the query embedding is memoized by query string', () async {
      var calls = 0;
      final s = SemanticSearch(
        index: index,
        embedder: (_) async {
          calls++;
          return emb([1, 0, 0]);
        },
      );
      await s.search('Pricing models');
      await s.search('pricing models ');
      await s.search('PRICING MODELS');
      expect(calls, 1);
      await s.search('something else');
      expect(calls, 2);
    });

    test('the memo is bounded and the least recently used entry goes first', () async {
      final seen = <String>[];
      final s = SemanticSearch(
        index: index,
        memoSize: 2,
        embedder: (t) async {
          seen.add(t);
          return emb([1, 0, 0]);
        },
      );
      await s.search('a');
      await s.search('b');
      await s.search('a'); // a is now the most recent
      await s.search('c'); // evicts b
      expect(s.memoLength, 2);
      await s.search('a');
      expect(seen, ['a', 'b', 'c']);
      await s.search('b');
      expect(seen.last, 'b');
    });

    test('a slow endpoint gives up after the timeout and reports nothing', () async {
      final never = Completer<Embedding>();
      final s = SemanticSearch(
        index: index,
        embedder: (_) => never.future,
        timeout: const Duration(milliseconds: 40),
      );
      final sw = Stopwatch()..start();
      expect(await s.search('slow'), isNull);
      expect(sw.elapsedMilliseconds, lessThan(1000));
    });

    test('a late answer is still remembered for the next identical query', () async {
      final answer = Completer<Embedding>();
      var calls = 0;
      final s = SemanticSearch(
        index: index,
        embedder: (_) {
          calls++;
          return answer.future;
        },
        timeout: const Duration(milliseconds: 30),
      );
      expect(await s.search('slow'), isNull);
      answer.complete(emb([1, 0, 0]));
      final hits = await s.search('slow');
      expect(hits, isNotNull);
      expect(calls, 1);
    });

    test('errors are silent, and a failure is not remembered', () async {
      var fail = true;
      final s = SemanticSearch(
        index: index,
        embedder: (_) async {
          if (fail) throw StateError('offline');
          return emb([1, 0, 0]);
        },
      );
      expect(await s.search('q'), isNull);
      fail = false;
      expect(await s.search('q'), isNotNull);
    });

    test('no backend, or empty text, is simply unavailable', () async {
      expect(await SemanticSearch(index: index, embedder: null).search('q'), isNull);
      expect(
        await SemanticSearch(index: index, embedder: (_) async => emb([1, 0, 0])).search('  '),
        isNull,
      );
    });

    test('an embedding of a model the vault does not have finds nothing, quietly', () async {
      final s = SemanticSearch(
        index: index,
        embedder: (_) async => emb([1, 0, 0, 0], m: 'unknown'),
      );
      expect(await s.search('q'), isEmpty);
    });
  });
}
