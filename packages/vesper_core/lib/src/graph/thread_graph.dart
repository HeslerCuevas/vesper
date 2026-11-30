import '../model/memory_thread.dart';

/// One undirected relationship between two cards, stored the one canonical way: the smaller
/// id is always [a]. This is the same shape the Drift `threads` table enforces with
/// `CHECK (a_id < b_id)` and `UNIQUE (a_id, b_id, type)`.
class ThreadEdge {
  const ThreadEdge._(this.a, this.b, this.type, this.confidence);

  /// The canonical edge between [x] and [y]. Throws when they are the same card: a card is
  /// never connected to itself.
  factory ThreadEdge(String x, String y, RelationshipType type, {double confidence = 1}) {
    if (x == y) throw ArgumentError.value(y, 'y', 'a thread never links a card to itself');
    return x.compareTo(y) < 0
        ? ThreadEdge._(x, y, type, confidence)
        : ThreadEdge._(y, x, type, confidence);
  }

  /// The smaller card id.
  final String a;

  /// The larger card id.
  final String b;
  final RelationshipType type;
  final double confidence;

  /// What makes two edges the same edge: the pair and the type, not the confidence.
  (String, String, RelationshipType) get key => (a, b, type);

  bool touches(String id) => a == id || b == id;

  /// The card at the other end of this edge from [id].
  String other(String id) => id == a ? b : a;

  @override
  String toString() => 'ThreadEdge($a - $b, ${type.name}, $confidence)';
}

/// What [ThreadGraph.add] did with a proposed edge.
enum ThreadAddResult {
  /// A new edge was stored.
  added,

  /// The edge existed with a lower confidence; it now carries the higher one.
  raised,

  /// The edge existed with an equal or higher confidence; nothing changed.
  duplicate,

  /// Both ends were the same card.
  selfLink,

  /// An end is not a card of the graph (never added, or deleted since).
  unknownCard,
}

/// The Memory Thread graph (spec 04, Requirement 8.2, PBT P6).
///
/// - There are no self-links and no duplicate edges: an edge is keyed by its canonical pair
///   and its type, and adding it again keeps the higher confidence.
/// - Edges read the same in both directions: [neighbors] of `x` holds `y` exactly when
///   [neighbors] of `y` holds `x`.
/// - An edge only ever joins two cards of the graph, and [removeCard] drops every edge of the
///   card it removes, so nothing dangles.
class ThreadGraph {
  final Set<String> _cards = {};
  final Map<(String, String, RelationshipType), ThreadEdge> _edges = {};
  final Map<String, Set<(String, String, RelationshipType)>> _incident = {};

  Set<String> get cards => Set.unmodifiable(_cards);
  List<ThreadEdge> get edges => List.unmodifiable(_edges.values);
  int get edgeCount => _edges.length;

  bool containsCard(String id) => _cards.contains(id);

  /// Adds a card with no edges. Returns false when it is already there.
  bool addCard(String id) => _cards.add(id);

  /// Proposes an edge between [x] and [y]. A repeat of an edge keeps the higher confidence.
  ThreadAddResult add(String x, String y, RelationshipType type, {double confidence = 1}) {
    if (x == y) return ThreadAddResult.selfLink;
    if (!_cards.contains(x) || !_cards.contains(y)) return ThreadAddResult.unknownCard;
    final edge = ThreadEdge(x, y, type, confidence: confidence);
    final existing = _edges[edge.key];
    if (existing != null) {
      if (edge.confidence <= existing.confidence) return ThreadAddResult.duplicate;
      _edges[edge.key] = edge;
      return ThreadAddResult.raised;
    }
    _edges[edge.key] = edge;
    _incident.putIfAbsent(edge.a, () => {}).add(edge.key);
    _incident.putIfAbsent(edge.b, () => {}).add(edge.key);
    return ThreadAddResult.added;
  }

  /// Removes one edge. Returns false when there was none.
  bool remove(String x, String y, RelationshipType type) {
    if (x == y) return false;
    final key = ThreadEdge(x, y, type).key;
    final edge = _edges.remove(key);
    if (edge == null) return false;
    _incident[edge.a]?.remove(key);
    _incident[edge.b]?.remove(key);
    return true;
  }

  /// Removes the card and every edge that touches it. Returns how many edges went with it.
  int removeCard(String id) {
    if (!_cards.remove(id)) return 0;
    final keys = [...?_incident.remove(id)];
    for (final key in keys) {
      final edge = _edges.remove(key);
      if (edge != null) _incident[edge.other(id)]?.remove(key);
    }
    return keys.length;
  }

  /// Every edge that touches [id].
  List<ThreadEdge> edgesOf(String id) => [
    for (final key in _incident[id] ?? const <(String, String, RelationshipType)>{}) _edges[key]!,
  ];

  /// The cards connected to [id], in either direction, optionally of some [types] only.
  Set<String> neighbors(String id, {Set<RelationshipType>? types}) => {
    for (final e in edgesOf(id))
      if (types == null || types.contains(e.type)) e.other(id),
  };
}
