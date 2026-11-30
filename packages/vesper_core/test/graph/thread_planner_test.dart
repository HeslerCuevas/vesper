import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

final _t0 = DateTime.utc(2026, 11, 1);

Embedding _vec(List<double> v, {String model = 'm', int? dims}) =>
    Embedding(model: model, dims: dims ?? v.length, vector: v);

ThreadCandidate _c(
  String id, {
  List<double>? vector,
  List<String> people = const [],
  int day = 0,
  String model = 'm',
}) => ThreadCandidate(
  id: id,
  createdAt: _t0.add(Duration(days: day)),
  embedding: vector == null ? null : _vec(vector, model: model),
  entities: {for (final p in people) p.toLowerCase()},
  entityLabels: {for (final p in people) p.toLowerCase(): p},
);

/// A unit vector at [degrees] from the first axis, so the cosine between two of them is known.
List<double> _angle(double degrees) {
  final r = degrees * math.pi / 180;
  return [math.cos(r), math.sin(r)];
}

void main() {
  group('cosine and shared entities', () {
    test('a cosine just over 0.78 links, just under does not', () {
      final source = _c('s', vector: [1, 0]);
      final links = ThreadPlanner.plan(
        source: source,
        others: [
          _c('hit', vector: [0.7801, math.sqrt(1 - 0.7801 * 0.7801)]),
          _c('miss', vector: [0.7799, math.sqrt(1 - 0.7799 * 0.7799)]),
        ],
      );
      expect(links.map((l) => l.targetId), ['hit']);
      expect(links.single.confidence, closeTo(0.7801, 1e-3));
    });

    test('two shared named entities link, one does not, and a price is not an entity', () {
      final source = _c('s', people: ['Carlos', 'Lima']);
      final links = ThreadPlanner.plan(
        source: source,
        others: [
          _c('two', people: ['carlos', 'lima', 'Ana']),
          _c('one', people: ['Carlos']),
        ],
      );
      expect(links.map((l) => l.targetId), ['two']);
      expect(links.single.explanation, 'Both mention Carlos and Lima.');
      expect(ThreadPlanner.entityKey(const Entity(type: EntityType.price, name: '\$40')), isNull);
      expect(
        ThreadPlanner.entityKey(const Entity(type: EntityType.person, name: '  Dr  Ana ')),
        'dr ana',
      );
    });

    test('vectors of different models or sizes are never compared', () {
      final source = _c('s', vector: [1, 0]);
      final links = ThreadPlanner.plan(
        source: source,
        others: [
          _c('other-model', vector: [1, 0], model: 'x'),
          _c('no-vector'),
        ],
      );
      expect(links, isEmpty);
    });
  });

  group('the cap and the order', () {
    test('keeps at most five links, best first', () {
      final source = _c('s', vector: [1, 0]);
      final others = [for (var i = 0; i < 9; i++) _c('o$i', vector: _angle(10.0 + i * 2))];
      final links = ThreadPlanner.plan(source: source, others: others);
      expect(links, hasLength(5));
      expect(links.map((l) => l.targetId), ['o0', 'o1', 'o2', 'o3', 'o4']);
      expect(
        links.map((l) => l.confidence).toList(),
        [...links.map((l) => l.confidence)]..sort((a, b) => b.compareTo(a)),
      );
    });

    test('links the card already has use up the room', () {
      final source = _c('s', vector: [1, 0]);
      final others = [for (var i = 0; i < 4; i++) _c('o$i', vector: _angle(5.0 + i))];
      expect(ThreadPlanner.plan(source: source, others: others, alreadyLinked: 3), hasLength(2));
      expect(ThreadPlanner.plan(source: source, others: others, alreadyLinked: 5), isEmpty);
    });

    test('the result does not depend on the order the candidates are listed in', () {
      final source = _c('s', vector: [1, 0]);
      final others = [
        _c('a', vector: _angle(10), day: 3),
        _c('b', vector: _angle(10), day: 5),
        _c('c', vector: _angle(10), day: 5),
      ];
      final one = ThreadPlanner.plan(source: source, others: others);
      final two = ThreadPlanner.plan(source: source, others: others.reversed);
      expect(one.map((l) => l.targetId), two.map((l) => l.targetId));
      // Equal scores: the newer card first, then the smaller id.
      expect(one.map((l) => l.targetId), ['b', 'c', 'a']);
    });

    test('never links a card to itself, and lists a target once', () {
      final source = _c('s', vector: [1, 0]);
      final links = ThreadPlanner.plan(
        source: source,
        others: [
          _c('s', vector: [1, 0]),
          _c('x', vector: [1, 0]),
          _c('x', vector: [1, 0]),
        ],
      );
      expect(links.map((l) => l.targetId), ['x']);
    });
  });

  group('the Oracle', () {
    test('its explanation replaces the built-in sentence for the same target', () {
      final source = _c('s', people: ['Carlos', 'Lima']);
      final links = ThreadPlanner.plan(
        source: source,
        others: [
          _c('a', people: ['Carlos', 'Lima']),
        ],
        oracle: {'a': '  Both are about the Lima trip.  '},
      );
      expect(links.single.explanation, 'Both are about the Lima trip.');
      expect(links.single.fromOracle, isTrue);
    });

    test('a pair only the Oracle proposed is kept at 0.7, with its sentence', () {
      final source = _c('s');
      final links = ThreadPlanner.plan(
        source: source,
        others: [_c('a'), _c('b')],
        oracle: {'a': 'Same project.', 'ghost': 'Not a card of the vault.'},
      );
      expect(links.map((l) => l.targetId), ['a']);
      expect(links.single.confidence, ThreadPlanner.oracleOnlyConfidence);
      expect(links.single.explanation, 'Same project.');
    });

    test('an empty Oracle sentence falls back to the built-in one', () {
      final source = _c('s', vector: [1, 0]);
      final links = ThreadPlanner.plan(
        source: source,
        others: [
          _c('a', vector: [1, 0]),
        ],
        oracle: {'a': '   '},
      );
      expect(links.single.explanation, 'These two read alike.');
    });
  });
}
