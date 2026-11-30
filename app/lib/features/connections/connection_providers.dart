import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';

/// One memory a card is connected to by a Memory Thread (spec 04, task 6.3).
@immutable
class ConnectedMemory {
  const ConnectedMemory({
    required this.threadId,
    required this.otherCardId,
    required this.type,
    required this.explanation,
    required this.confidence,
  });

  final String threadId;
  final String otherCardId;
  final RelationshipType type;
  final String explanation;
  final double confidence;

  @override
  bool operator ==(Object other) =>
      other is ConnectedMemory &&
      other.threadId == threadId &&
      other.otherCardId == otherCardId &&
      other.type == type &&
      other.explanation == explanation &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(threadId, otherCardId, type, explanation, confidence);
}

RelationshipType relationshipOf(String stored) => RelationshipType.values.firstWhere(
  (t) => _snake(t.name) == stored,
  orElse: () => RelationshipType.semanticLink,
);

String _snake(String camel) =>
    camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m.group(0)!.toLowerCase()}');

/// The memories linked to [cardId] by `semantic_link` or `serendipity` threads, strongest first.
/// Contradictions are listed apart, under Contradiction alerts. Updates as threads are written.
final connectedMemoriesProvider = StreamProvider.autoDispose.family<List<ConnectedMemory>, String>((
  ref,
  cardId,
) {
  final db = ref.watch(databaseProvider);
  final query = db.select(db.threads)
    ..where(
      (t) =>
          (t.aId.equals(cardId) | t.bId.equals(cardId)) &
          t.type.isIn(const ['semantic_link', 'serendipity']),
    )
    ..orderBy([(t) => OrderingTerm.desc(t.confidence), (t) => OrderingTerm.asc(t.id)]);
  return query.watch().map(
    (rows) => [
      for (final r in rows)
        ConnectedMemory(
          threadId: r.id,
          otherCardId: r.aId == cardId ? r.bId : r.aId,
          type: relationshipOf(r.type),
          explanation: r.explanation,
          confidence: r.confidence,
        ),
    ],
  );
});
