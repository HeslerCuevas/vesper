import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';

/// Keeps the People Dossiers up to date (spec 04, task 8.1, Requirement 12) and lets the user
/// rename or merge them (task 8.3).
///
/// After every digestion [rebuild] reads the people each card mentions, hands them to
/// [DossierBuilder] and stores the result: a dossier appears at two mentions, matches names
/// by case and title and by alias, takes a bare first name only when it is unambiguous, gains the
/// Oracle's traits (each with its source card) and joins the open action items that involve the
/// person. Nothing here ever deletes a dossier except [merge], at the user's request.
class DossierService {
  DossierService(VesperDatabase db) : _db = db;

  final VesperDatabase _db;

  /// Brings every dossier in line with the vault after [card] was digested, adding the traits
  /// of [oracle] (read from [card]).
  Future<void> rebuild(MemoryCard card, OracleResult oracle) async {
    final mentions = await _mentions();
    final existing = await load();
    final traits = [
      for (final t in oracle.dossierTraits)
        TraitProposal(personName: t.personName, text: t.text, sourceCardId: card.id),
    ];
    final built = DossierBuilder.build(
      mentions: mentions,
      existing: existing,
      traits: traits,
      now: clock.now().toUtc(),
    );
    final items = await _openItems();
    final before = {for (final d in existing) d.id: d};
    for (final d in built) {
      final had = before[d.id];
      // What was established before is kept: a seeded or earlier mention whose card no longer
      // names the person by entity is not silently dropped (a deleted card leaves by cascade).
      final kept = [
        ...d.mentionedInCardIds,
        for (final id in had?.mentionedInCardIds ?? const <String>[])
          if (!d.mentionedInCardIds.contains(id)) id,
      ];
      final joined = d.copyWith(mentionedInCardIds: kept);
      final withItems = joined.copyWith(
        openActionItemIds: DossierBuilder.openItemsFor(joined, items, everyone: built),
      );
      if (had != null && _same(had, withItems)) continue;
      await _write(withItems);
    }
  }

  /// Adds [proposals], traits somebody else read (the Seance Crew's insights file), to the people
  /// they name. A trait lands only on a dossier that already exists, only when its source card
  /// really mentions the person, and never twice. Nothing else about a dossier changes: no
  /// rename, no merge, no mention. Returns how many traits were added.
  Future<int> addTraits(List<TraitProposal> proposals) async {
    if (proposals.isEmpty) return 0;
    final existing = await load();
    final built = DossierBuilder.build(
      mentions: await _mentions(),
      existing: existing,
      traits: proposals,
      now: clock.now().toUtc(),
    );
    final before = {for (final d in existing) d.id: d};
    var added = 0;
    for (final d in built) {
      final had = before[d.id];
      if (had == null) continue;
      // A dossier holds at most 40 traits (the contract).
      final traits = d.aggregatedTraits.take(40).toList();
      final grew = traits.length - had.aggregatedTraits.length;
      if (grew <= 0) continue;
      added += grew;
      await _write(had.copyWith(aggregatedTraits: traits, lastUpdatedAt: d.lastUpdatedAt));
    }
    return added;
  }

  /// Every dossier with its mentions, as stored.
  Future<List<PersonDossier>> load() async {
    final rows = await _db.select(_db.dossiers).get();
    final mentionRows = await _db.select(_db.dossierMentions).get();
    final byDossier = <String, List<String>>{};
    for (final m in mentionRows) {
      (byDossier[m.dossierId] ??= []).add(m.cardId);
    }
    return [for (final r in rows) _fromRow(r, byDossier[r.id] ?? const [])];
  }

  /// Gives dossier [id] a new name. The old name stays as an alias, so later mentions still
  /// find the person. Does nothing for an empty name.
  Future<void> rename(String id, String newName) async {
    final d = (await load()).where((d) => d.id == id).firstOrNull;
    if (d == null) return;
    final renamed = DossierBuilder.rename(d, newName, now: clock.now().toUtc());
    if (renamed != d) await _write(renamed);
  }

  /// Folds dossier [absorbId] into [keepId]: one dossier with both names as its name and aliases,
  /// all their cards, traits and open items. The cards themselves are never touched.
  Future<void> merge(String keepId, String absorbId) async {
    if (keepId == absorbId) return;
    await _db.transaction(() async {
      final all = await load();
      final keep = all.where((d) => d.id == keepId).firstOrNull;
      final absorb = all.where((d) => d.id == absorbId).firstOrNull;
      if (keep == null || absorb == null) return;
      final merged = DossierBuilder.merge(keep, absorb, now: clock.now().toUtc());
      await _write(merged);
      await (_db.delete(_db.dossiers)..where((d) => d.id.equals(absorbId))).go();
    });
  }

  // ------------------------------------------------------------------ reading

  /// The person names of every card, newest information from the stored `derived` JSON. Only
  /// cards that name a person are parsed.
  Future<List<PersonMention>> _mentions() async {
    final rows = await _db.select(_db.cards).get();
    final out = <PersonMention>[];
    for (final row in rows) {
      final raw = row.derived['entities'];
      if (raw is! List) continue;
      final names = [
        for (final e in raw)
          if (e is Map && e['type'] == 'person' && e['name'] is String) (e['name']! as String),
      ];
      if (names.isNotEmpty) {
        out.add(PersonMention(cardId: row.id, createdAt: row.createdAt, names: names));
      }
    }
    return out;
  }

  Future<List<OpenItemRef>> _openItems() async {
    final rows = await (_db.select(
      _db.actionItems,
    )..where((a) => a.status.isIn([ActionStatus.open.name, ActionStatus.snoozed.name]))).get();
    return [
      for (final a in rows)
        OpenItemRef(
          id: a.id,
          sourceCardId: a.sourceCardId,
          title: a.title,
          contextSnippet: a.contextSnippet,
        ),
    ];
  }

  static PersonDossier _fromRow(DossierRow r, List<String> cards) {
    var traits = const <DossierTrait>[];
    try {
      final decoded = jsonDecode(r.traits);
      if (decoded is List) {
        traits = [
          for (final t in decoded)
            if (t is Map && t['text'] is String && t['sourceCardId'] is String)
              DossierTrait(text: t['text']! as String, sourceCardId: t['sourceCardId']! as String),
        ];
      }
    } on FormatException {
      // Unreadable traits are treated as none; the next digestion adds them again.
    }
    return PersonDossier(
      id: r.id,
      name: r.name,
      aliases: r.aliases,
      aggregatedTraits: traits,
      mentionedInCardIds: cards,
      openActionItemIds: r.openActionItemIds,
      lastUpdatedAt: r.lastUpdatedAt,
    );
  }

  static bool _same(PersonDossier a, PersonDossier b) =>
      a.name == b.name &&
      _eq(a.aliases, b.aliases) &&
      _eq(a.mentionedInCardIds, b.mentionedInCardIds) &&
      _eq(a.openActionItemIds, b.openActionItemIds) &&
      a.aggregatedTraits.length == b.aggregatedTraits.length &&
      a.lastUpdatedAt == b.lastUpdatedAt;

  static bool _eq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // ------------------------------------------------------------------ writing

  /// Stores [d] and its mentions together, or neither.
  Future<void> _write(PersonDossier d) => _db.transaction(() => _writeRows(d));

  Future<void> _writeRows(PersonDossier d) async {
    await _db
        .into(_db.dossiers)
        .insertOnConflictUpdate(
          DossiersCompanion.insert(
            id: d.id,
            name: d.name,
            aliases: d.aliases,
            traits: jsonEncode([
              for (final t in d.aggregatedTraits) {'text': t.text, 'sourceCardId': t.sourceCardId},
            ]),
            openActionItemIds: d.openActionItemIds,
            lastUpdatedAt: d.lastUpdatedAt,
          ),
        );
    await (_db.delete(_db.dossierMentions)..where((m) => m.dossierId.equals(d.id))).go();
    // A mention row needs its card: a merge can carry the id of a card since deleted.
    final live = {
      for (final r in await (_db.selectOnly(_db.cards)..addColumns([_db.cards.id])).get())
        r.read(_db.cards.id),
    };
    for (final cardId in d.mentionedInCardIds.toSet()) {
      if (!live.contains(cardId)) continue;
      await _db
          .into(_db.dossierMentions)
          .insert(DossierMentionsCompanion.insert(dossierId: d.id, cardId: cardId));
    }
  }
}
