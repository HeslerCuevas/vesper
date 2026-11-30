import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/db/vesper_database.dart';

/// What the resolution note says when the user settles a contradiction (Requirement 10.4).
const resolvedNote = 'I changed my mind';

/// One contradiction between two memories (spec 04, task 7).
@immutable
class Contradiction {
  const Contradiction({
    required this.threadId,
    required this.newerCardId,
    required this.olderCardId,
    required this.newSpan,
    required this.oldSpan,
    required this.explanation,
    required this.confidence,
    this.resolution,
  });

  factory Contradiction.fromRow(ThreadRow row) {
    final quotes = row.quotes;
    final newer = row.sourceCardId;
    return Contradiction(
      threadId: row.id,
      newerCardId: newer,
      olderCardId: row.aId == newer ? row.bId : row.aId,
      newSpan: (quotes?['sourceSpan'] as String?) ?? '',
      oldSpan: (quotes?['targetSpan'] as String?) ?? '',
      explanation: row.explanation,
      confidence: row.confidence,
      resolution: _resolutionOf(row.resolution),
    );
  }

  final String threadId;

  /// The card that carries the badge: the one whose words disagree with an earlier memory.
  final String newerCardId;
  final String olderCardId;

  /// The quoted span in the newer card, and the one in the earlier card.
  final String newSpan;
  final String oldSpan;
  final String explanation;
  final double confidence;
  final ThreadResolution? resolution;

  /// Neither dismissed nor resolved: the badge shows and the alert is open.
  bool get isActive => resolution == null;
  bool get isDismissed => resolution?.state == ResolutionState.dismissed;
  bool get isResolved => resolution?.state == ResolutionState.resolved;

  /// The other card of the pair, seen from [cardId].
  String otherThan(String cardId) => cardId == newerCardId ? olderCardId : newerCardId;

  @override
  bool operator ==(Object other) =>
      other is Contradiction &&
      other.threadId == threadId &&
      other.newerCardId == newerCardId &&
      other.olderCardId == olderCardId &&
      other.newSpan == newSpan &&
      other.oldSpan == oldSpan &&
      other.explanation == explanation &&
      other.confidence == confidence &&
      other.resolution == resolution;

  @override
  int get hashCode => Object.hash(
    threadId,
    newerCardId,
    olderCardId,
    newSpan,
    oldSpan,
    explanation,
    confidence,
    resolution,
  );
}

ThreadResolution? _resolutionOf(Map<String, Object?>? json) {
  if (json == null) return null;
  try {
    return ThreadResolution.fromJson(Map<String, dynamic>.from(json));
  } on Object {
    // A resolution that cannot be read still means "the user dealt with it".
    return ThreadResolution(state: ResolutionState.dismissed, at: clock.now().toUtc());
  }
}

/// Every contradiction in the vault, strongest first. There are few of them, so one watch serves
/// every card's badge and every Contradiction alerts section.
final contradictionsProvider = StreamProvider<List<Contradiction>>((ref) {
  final db = ref.watch(databaseProvider);
  final query = db.select(db.threads)
    ..where((t) => t.type.equals('contradiction'))
    ..orderBy([(t) => OrderingTerm.desc(t.confidence), (t) => OrderingTerm.asc(t.id)]);
  return query.watch().map((rows) => [for (final r in rows) Contradiction.fromRow(r)]);
});

/// The open contradictions by the card that carries the badge (the newer one).
final contradictionBadgesProvider = Provider<Map<String, List<Contradiction>>>((ref) {
  final all = ref.watch(contradictionsProvider).value ?? const <Contradiction>[];
  final out = <String, List<Contradiction>>{};
  for (final c in all) {
    if (c.isActive) (out[c.newerCardId] ??= []).add(c);
  }
  return out;
});

/// Every contradiction that involves [cardId], on either side.
final contradictionsOfCardProvider = Provider.family<List<Contradiction>, String>((ref, cardId) {
  final all = ref.watch(contradictionsProvider).value ?? const <Contradiction>[];
  return [
    for (final c in all)
      if (c.newerCardId == cardId || c.olderCardId == cardId) c,
  ];
});

/// Dismissing and resolving (spec 04, task 7.3, Requirement 10.4). Neither deletes a card, or
/// even the thread: the contradiction stays on record with what the user did about it.
class ContradictionActions {
  ContradictionActions(this._db);

  final VesperDatabase _db;

  /// Hides the flag. The memories stay as they are.
  Future<void> dismiss(String threadId) => _write(threadId, ResolutionState.dismissed);

  /// Records "Resolved, I changed my mind" as the thread's resolution note.
  Future<void> resolve(String threadId) =>
      _write(threadId, ResolutionState.resolved, note: resolvedNote);

  /// Puts a dismissed or resolved contradiction back, for an undo.
  Future<void> reopen(String threadId) =>
      (_db.update(_db.threads)
            ..where((t) => t.id.equals(threadId) & t.type.equals('contradiction')))
          .write(const ThreadsCompanion(resolution: Value(null)));

  Future<void> _write(String threadId, ResolutionState state, {String? note}) {
    final resolution = ThreadResolution(state: state, note: note, at: clock.now().toUtc());
    // Through JSON, so the stored map holds plain values whatever the model class emits.
    final json = jsonDecode(jsonEncode(resolution.toJson())) as Map<String, Object?>;
    return (_db.update(_db.threads)
          ..where((t) => t.id.equals(threadId) & t.type.equals('contradiction')))
        .write(ThreadsCompanion(resolution: Value(json)));
  }
}

final contradictionActionsProvider = Provider<ContradictionActions>(
  (ref) => ContradictionActions(ref.watch(databaseProvider)),
);
