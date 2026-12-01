@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:kiri_check/stateful_test.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// PBT P6, stateful (spec 04 task 6.1, Requirement 8.2).
///
/// A plain model (a set of cards and a map from a canonical key to the best confidence seen) is
/// driven with random commands against [ThreadGraph]. Whatever the sequence:
///
/// - the graph never holds a self-link or two edges with the same key;
/// - neighbors are symmetric: `y` is a neighbor of `x` exactly when `x` is a neighbor of `y`;
/// - deleting a card drops every edge it had, and nothing else, so no edge dangles;
/// - a repeated proposal keeps the higher confidence and never creates a second edge.
void main() {
  configurePbt();

  property('property P6: no self-links, no duplicates, symmetric neighbors, no dangling edges', () {
    // KIRI_RUNS (100 locally, 300 in CI) is the number of command sequences.
    runBehavior(_GraphBehavior(), maxCycles: KiriCheck.maxExamples, maxSteps: 60);
  });

  group('ThreadGraph', () {
    test('an edge is stored once, whichever way round it is proposed', () {
      final g = ThreadGraph()
        ..addCard('a')
        ..addCard('b');
      expect(
        g.add('b', 'a', RelationshipType.semanticLink, confidence: 0.8),
        ThreadAddResult.added,
      );
      expect(
        g.add('a', 'b', RelationshipType.semanticLink, confidence: 0.6),
        ThreadAddResult.duplicate,
      );
      expect(
        g.add('a', 'b', RelationshipType.semanticLink, confidence: 0.9),
        ThreadAddResult.raised,
      );
      expect(g.edgeCount, 1);
      expect(g.edges.single.a, 'a');
      expect(g.edges.single.b, 'b');
      expect(g.edges.single.confidence, 0.9);
    });

    test('the same pair may carry one edge of each type', () {
      final g = ThreadGraph()
        ..addCard('a')
        ..addCard('b');
      g.add('a', 'b', RelationshipType.semanticLink);
      g.add('a', 'b', RelationshipType.contradiction);
      expect(g.edgeCount, 2);
      expect(g.neighbors('a'), {'b'});
      expect(g.neighbors('a', types: {RelationshipType.serendipity}), isEmpty);
    });

    test('a self-link and an edge to an unknown card are refused', () {
      final g = ThreadGraph()..addCard('a');
      expect(g.add('a', 'a', RelationshipType.semanticLink), ThreadAddResult.selfLink);
      expect(g.add('a', 'ghost', RelationshipType.semanticLink), ThreadAddResult.unknownCard);
      expect(() => ThreadEdge('a', 'a', RelationshipType.semanticLink), throwsArgumentError);
      expect(g.edgeCount, 0);
    });

    test('removing a card removes its edges and only its edges', () {
      final g = ThreadGraph();
      for (final id in ['a', 'b', 'c']) {
        g.addCard(id);
      }
      g.add('a', 'b', RelationshipType.semanticLink);
      g.add('b', 'c', RelationshipType.semanticLink);
      g.add('a', 'c', RelationshipType.contradiction);
      expect(g.removeCard('b'), 2);
      expect(g.edges.map((e) => e.key), [('a', 'c', RelationshipType.contradiction)]);
      expect(g.neighbors('c'), {'a'});
      expect(g.removeCard('b'), 0, reason: 'deleting twice is a no-op');
    });
  });
}

// ----------------------------------------------------------------------- model

typedef _Key = (String, String, RelationshipType);

final class _Model {
  final Set<String> cards = {};
  final Map<_Key, double> edges = {};
  int serial = 0;

  static _Key keyOf(String x, String y, RelationshipType t) =>
      x.compareTo(y) < 0 ? (x, y, t) : (y, x, t);

  List<String> get sortedCards => cards.toList()..sort();

  void deleteCard(String id) {
    cards.remove(id);
    edges.removeWhere((k, _) => k.$1 == id || k.$2 == id);
  }
}

final class _System {
  _System(this.model);

  /// The same object the framework updates, so at the start of every command it describes the
  /// state the previous commands left behind.
  final _Model model;
  final ThreadGraph graph = ThreadGraph();

  /// Compares the graph with the model and checks every structural rule. Runs at the start of
  /// each command, so every state in the sequence is audited and not only the last one.
  void audit() {
    final m = model;
    final edges = graph.edges;
    expect(graph.cards, m.cards, reason: 'the cards in the graph');

    final keys = <_Key>{};
    for (final e in edges) {
      expect(e.a, isNot(e.b), reason: 'no self-links: ${e.a}');
      expect(e.a.compareTo(e.b) < 0, isTrue, reason: 'canonical order of ${e.a} and ${e.b}');
      expect(keys.add(e.key), isTrue, reason: 'no duplicate edge ${e.key}');
      expect(graph.cards, containsAll([e.a, e.b]), reason: 'no dangling edge ${e.key}');
    }
    expect(
      {for (final e in edges) e.key: e.confidence},
      m.edges,
      reason: 'the edges and their best confidence',
    );

    for (final x in graph.cards) {
      for (final y in graph.neighbors(x)) {
        expect(graph.neighbors(y), contains(x), reason: 'symmetric neighbors of $x and $y');
      }
      expect(graph.neighbors(x), isNot(contains(x)));
      expect(
        {for (final e in graph.edgesOf(x)) e.key},
        {
          for (final k in m.edges.keys)
            if (k.$1 == x || k.$2 == x) k,
        },
        reason: 'the edges of $x',
      );
    }
  }

  /// Audits the state first, then runs [body].
  R step<R>(R Function() body) {
    audit();
    return body();
  }
}

final class _GraphBehavior extends Behavior<_Model, _System> {
  @override
  _Model initialState() => _Model();

  @override
  _System createSystem(_Model s) => _System(s);

  @override
  void destroySystem(_System system) {}

  @override
  List<Command<_Model, _System>> generateCommands(_Model s) {
    // A small pool of names, so proposals often repeat, mirror and name a card that is not (or no
    // longer) there. Shrinking can also leave a command on a card that is already gone.
    final names = constantFrom(['c0', 'c1', 'c2', 'c3', 'c4', 'c5', 'c6']);
    final types = constantFrom(RelationshipType.values);
    final confidence = integer(min: 1, max: 100).map((n) => n / 100);

    return [
      Action1<_Model, _System, String, bool>(
        'add a card',
        names,
        nextState: (m, id) => m.cards.add(id),
        run: (sys, id) => sys.step(() => sys.graph.addCard(id)),
        postcondition: (m, id, added) => true,
      ),
      Action4<_Model, _System, String, String, RelationshipType, double, ThreadAddResult>(
        'add a proposal',
        names,
        names,
        types,
        confidence,
        nextState: (m, x, y, type, c) {
          if (x == y || !m.cards.contains(x) || !m.cards.contains(y)) return;
          final key = _Model.keyOf(x, y, type);
          final had = m.edges[key];
          if (had == null || c > had) m.edges[key] = c;
        },
        run: (sys, x, y, type, c) => sys.step(() => sys.graph.add(x, y, type, confidence: c)),
        postcondition: (m, x, y, type, c, result) {
          // The model has already applied the proposal, so judge the result by what was possible.
          if (x == y) {
            expect(result, ThreadAddResult.selfLink);
          } else if (!m.cards.contains(x) || !m.cards.contains(y)) {
            expect(result, ThreadAddResult.unknownCard);
          } else {
            expect(
              result,
              isIn([ThreadAddResult.added, ThreadAddResult.raised, ThreadAddResult.duplicate]),
            );
          }
          return true;
        },
      ),
      Action1<_Model, _System, String, int>(
        'delete a card',
        names,
        nextState: (m, id) => m.deleteCard(id),
        run: (sys, id) => sys.step(() => sys.graph.removeCard(id)),
      ),
      Action3<_Model, _System, String, String, RelationshipType, bool>(
        'remove one edge',
        names,
        names,
        types,
        nextState: (m, x, y, type) {
          if (x != y) m.edges.remove(_Model.keyOf(x, y, type));
        },
        run: (sys, x, y, type) => sys.step(() => sys.graph.remove(x, y, type)),
      ),
      Action0<_Model, _System, void>(
        'audit the whole graph against the model',
        nextState: (m) {},
        run: (sys) => sys.audit(),
      ),
      if (s.cards.isNotEmpty)
        Action1<_Model, _System, String, void>(
          'read the neighbors of a card',
          constantFrom(s.sortedCards),
          precondition: (m, id) => m.cards.contains(id),
          nextState: (m, id) {},
          run: (sys, id) => sys.step(() {
            for (final n in sys.graph.neighbors(id)) {
              expect(sys.graph.neighbors(n), contains(id));
            }
          }),
        ),
    ];
  }
}
