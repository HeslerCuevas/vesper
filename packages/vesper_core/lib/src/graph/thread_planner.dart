import '../model/common.dart';
import '../model/memory_card.dart';
import '../search/hash_embedding.dart';

/// What the thread planner needs to know about one card.
class ThreadCandidate {
  const ThreadCandidate({
    required this.id,
    required this.createdAt,
    this.embedding,
    this.entities = const {},
    this.entityLabels = const {},
  });

  /// Reads a candidate from a stored card.
  factory ThreadCandidate.fromCard(MemoryCard card) {
    final labels = <String, String>{};
    for (final e in card.entities) {
      final key = ThreadPlanner.entityKey(e);
      if (key != null) labels.putIfAbsent(key, () => e.name.trim());
    }
    return ThreadCandidate(
      id: card.id,
      createdAt: card.createdAt,
      embedding: card.embedding,
      entities: labels.keys.toSet(),
      entityLabels: labels,
    );
  }

  final String id;
  final DateTime createdAt;
  final Embedding? embedding;

  /// Normalized names of the named entities (see [ThreadPlanner.entityKey]).
  final Set<String> entities;

  /// A readable name for each key in [entities].
  final Map<String, String> entityLabels;
}

/// One `semantic_link` the planner wants written between the source card and [targetId].
class ThreadProposal {
  const ThreadProposal({
    required this.targetId,
    required this.confidence,
    required this.explanation,
    this.cosine,
    this.sharedEntities = const [],
    this.fromOracle = false,
  });

  final String targetId;

  /// In (0, 1]: the cosine when that qualified, a score for shared entities, or 0.7 for a
  /// link only the Oracle proposed.
  final double confidence;

  /// The Oracle's sentence when it gave one, else a plain one built from what the cards share.
  final String explanation;
  final double? cosine;
  final List<String> sharedEntities;
  final bool fromOracle;
}

/// Decides which existing cards a freshly digested card is connected to (spec 04, task 6.2,
/// Requirement 8.1). Pure: the app's `ThreadWeaver` loads the candidates and writes the result.
///
/// A card links to another when their embeddings have cosine similarity of at least
/// [cosineThreshold], or they share at least [minSharedEntities] named entities, or the
/// Oracle proposed the pair. At most [maxLinks] links are kept per card, best first, and the
/// Oracle's explanation for a target replaces the built-in one.
abstract final class ThreadPlanner {
  static const cosineThreshold = 0.78;
  static const minSharedEntities = 2;
  static const maxLinks = 5;

  /// Confidence of a pair the Oracle proposed that neither measure supports.
  static const oracleOnlyConfidence = 0.7;

  /// The comparable name of a named entity, or null for one that says nothing about what a
  /// memory is about (a price, an empty name). Case-folded, with spaces collapsed.
  static String? entityKey(Entity entity) {
    if (entity.type == EntityType.price || entity.type == EntityType.other) return null;
    final key = entity.name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    return key.isEmpty ? null : key;
  }

  /// The links [source] should have, best first, at most `maxLinks - alreadyLinked` of them.
  ///
  /// [oracle] maps a target card id to the Oracle's explanation (possibly empty) for the cards
  /// it proposed. A target that is not among [others] is ignored.
  static List<ThreadProposal> plan({
    required ThreadCandidate source,
    required Iterable<ThreadCandidate> others,
    Map<String, String> oracle = const {},
    int alreadyLinked = 0,
  }) {
    final room = maxLinks - alreadyLinked;
    if (room <= 0) return const [];

    final found = <(ThreadProposal, DateTime)>[];
    final seen = <String>{source.id};
    for (final other in others) {
      if (!seen.add(other.id)) continue;
      final cosine = _cosine(source.embedding, other.embedding);
      final shared = [
        for (final key in source.entities)
          if (other.entities.contains(key)) key,
      ]..sort();
      final proposed = oracle.containsKey(other.id);

      final cosineScore = cosine != null && cosine >= cosineThreshold ? cosine : 0.0;
      final entityScore = shared.length >= minSharedEntities
          ? (0.7 + 0.05 * shared.length).clamp(0.0, 0.95)
          : 0.0;
      final oracleScore = proposed ? oracleOnlyConfidence : 0.0;
      final confidence = [cosineScore, entityScore, oracleScore].reduce((a, b) => a > b ? a : b);
      if (confidence <= 0) continue;

      final labels = [for (final key in shared) source.entityLabels[key] ?? key];
      final said = (oracle[other.id] ?? '').trim();
      found.add((
        ThreadProposal(
          targetId: other.id,
          confidence: confidence.clamp(0.0, 1.0),
          explanation: said.isNotEmpty
              ? said
              : (shared.length >= minSharedEntities
                    ? _sharedSentence(labels)
                    : 'These two read alike.'),
          cosine: cosine,
          sharedEntities: labels,
          fromOracle: proposed,
        ),
        other.createdAt,
      ));
    }
    // Best first. Ties go to the newer card, then to the smaller id, so the order never
    // depends on how the candidates were listed.
    found.sort((x, y) {
      final byScore = y.$1.confidence.compareTo(x.$1.confidence);
      if (byScore != 0) return byScore;
      final byDate = y.$2.compareTo(x.$2);
      return byDate != 0 ? byDate : x.$1.targetId.compareTo(y.$1.targetId);
    });
    return [for (final f in found.take(room)) f.$1];
  }

  static double? _cosine(Embedding? a, Embedding? b) {
    if (a == null || b == null || a.model != b.model || a.dims != b.dims) return null;
    if (a.vector.length != b.vector.length || a.vector.isEmpty) return null;
    return HashEmbedding.cosine(a.vector, b.vector);
  }

  static String _sharedSentence(List<String> names) {
    final shown = names.take(3).toList();
    final list = shown.length == 1
        ? shown.first
        : '${shown.take(shown.length - 1).join(', ')} and ${shown.last}';
    return 'Both mention $list.';
  }
}
