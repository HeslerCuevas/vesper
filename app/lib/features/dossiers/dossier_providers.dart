import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/digest_providers.dart' show dossierServiceProvider;
import '../../app/providers.dart';
import '../../data/db/vesper_database.dart';

/// Every stored dossier with its mentions, re-read whenever a dossier or a mention changes.
final dossiersProvider = StreamProvider<List<PersonDossier>>((ref) {
  final db = ref.watch(databaseProvider);
  final service = ref.watch(dossierServiceProvider);
  // The query returns a fingerprint of both tables, so a stream that emits only on a changed
  // result still fires for every rename, merge, alias, trait or mention.
  return db
      .customSelect(
        "SELECT (SELECT IFNULL(group_concat(id || '|' || name || '|' || aliases || '|' || traits "
        "|| '|' || open_action_item_ids || '|' || last_updated_at, ';'), '') FROM dossiers) AS d, "
        "(SELECT IFNULL(group_concat(dossier_id || '|' || card_id, ';'), '') "
        'FROM dossier_mentions) AS m',
        readsFrom: {db.dossiers, db.dossierMentions},
      )
      .watch()
      .asyncMap((_) => service.load());
});

/// A dossier as the Dossiers section lists it: the person, how many live memories mention them
/// and when the latest of those was kept.
@immutable
class DossierEntry {
  const DossierEntry({required this.dossier, required this.mentions, required this.lastMention});

  final PersonDossier dossier;

  /// The cards that still exist, oldest first.
  final List<MemoryCard> mentions;
  final DateTime lastMention;
}

/// The dossiers that have at least one live memory, most recently mentioned first (ties by
/// name, so the order is stable).
final dossierEntriesProvider = Provider<List<DossierEntry>>((ref) {
  final dossiers = ref.watch(dossiersProvider).value ?? const <PersonDossier>[];
  final cards = ref.watch(allCardsProvider).value ?? const <MemoryCard>[];
  final byId = {for (final c in cards) c.id: c};
  final out = <DossierEntry>[];
  for (final d in dossiers) {
    final live = [for (final id in d.mentionedInCardIds) ?byId[id]]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (live.isEmpty) continue;
    out.add(DossierEntry(dossier: d, mentions: live, lastMention: live.last.createdAt));
  }
  out.sort((a, b) {
    final byDate = b.lastMention.compareTo(a.lastMention);
    return byDate != 0 ? byDate : a.dossier.name.compareTo(b.dossier.name);
  });
  return out;
});

/// One dossier entry by id, or null when it does not exist (or nothing mentions it any more).
final dossierEntryProvider = Provider.family<DossierEntry?, String>((ref, id) {
  for (final e in ref.watch(dossierEntriesProvider)) {
    if (e.dossier.id == id) return e;
  }
  return null;
});

/// The dossiers of the people [cardId] mentions, most recently mentioned first.
final dossiersOfCardProvider = Provider.family<List<DossierEntry>, String>((ref, cardId) {
  return [
    for (final e in ref.watch(dossierEntriesProvider))
      if (e.dossier.mentionedInCardIds.contains(cardId)) e,
  ];
});

/// The open action items that involve a person: from a memory that mentions them, or naming them.
final dossierOpenItemsProvider = StreamProvider.family<List<ActionItemRow>, String>((ref, id) {
  final db = ref.watch(databaseProvider);
  final entry = ref.watch(dossierEntryProvider(id));
  final everyone = [for (final e in ref.watch(dossierEntriesProvider)) e.dossier];
  if (entry == null) return Stream.value(const <ActionItemRow>[]);
  // A snoozed task is still open work: it comes back by itself at its new date.
  final query = db.select(db.actionItems)
    ..where((a) => a.status.isIn([ActionStatus.open.name, ActionStatus.snoozed.name]));
  return query.watch().map((rows) {
    final ids = DossierBuilder.openItemsFor(
      entry.dossier,
      [
        for (final a in rows)
          OpenItemRef(
            id: a.id,
            sourceCardId: a.sourceCardId,
            title: a.title,
            contextSnippet: a.contextSnippet,
          ),
      ],
      mentionedCards: {for (final c in entry.mentions) c.id},
      everyone: everyone,
    ).toSet();
    return [
      for (final a in rows)
        if (ids.contains(a.id)) a,
    ]..sort((a, b) => (a.dueDate ?? DateTime.utc(9999)).compareTo(b.dueDate ?? DateTime.utc(9999)));
  });
});

/// What a person shared: the books, tools, places and organizations that came up in memories that
/// mention them and read like a recommendation.
@immutable
class SharedRecommendation {
  const SharedRecommendation({required this.name, required this.type, required this.cardId});

  final String name;
  final EntityType type;

  /// The memory it came up in (the most recent one).
  final String cardId;
}

/// The words that mark a memory as passing something on.
final _recommendationCue = RegExp(
  r'\b(recommend\w*|suggest\w*|tip|try|try out|check out|told me about|worth (?:a |the )?(?:look|read|try|watch)|you should)\b',
  caseSensitive: false,
);

/// The recommendations in [cards] (the memories that mention one person), newest first, one per
/// name. [personKeys] are the person's own comparable names, so they are never listed as a thing.
List<SharedRecommendation> recommendationsIn(List<MemoryCard> cards, Set<String> personKeys) {
  const kinds = {EntityType.book, EntityType.tool, EntityType.place, EntityType.organization};
  final newestFirst = [...cards]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final seen = <String>{};
  final out = <SharedRecommendation>[];
  for (final card in newestFirst) {
    final text = [
      ?card.headline,
      ?card.summary,
      for (final r in card.rawInputs) ?r.text,
      for (final s in card.transcriptSegments ?? const <TranscriptSegment>[]) s.text,
    ].join(' ');
    if (!_recommendationCue.hasMatch(text)) continue;
    for (final e in card.entities) {
      if (!kinds.contains(e.type)) continue;
      final key = ThreadPlanner.entityKey(e);
      if (key == null || personKeys.contains(PersonNames.key(e.name))) continue;
      if (seen.add(key)) {
        out.add(SharedRecommendation(name: e.name.trim(), type: e.type, cardId: card.id));
      }
    }
  }
  return out;
}

/// The recommendations that came with [id]'s dossier.
final dossierRecommendationsProvider = Provider.family<List<SharedRecommendation>, String>((
  ref,
  id,
) {
  final entry = ref.watch(dossierEntryProvider(id));
  if (entry == null) return const [];
  final keys = {
    for (final n in [entry.dossier.name, ...entry.dossier.aliases]) PersonNames.key(n),
  };
  return recommendationsIn(entry.mentions, keys);
});
