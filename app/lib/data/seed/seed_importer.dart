import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../services/vesper_log.dart';
import '../cards/card_repository.dart';
import '../db/vesper_database.dart';
import '../media/media_store.dart';
import '../settings/settings_repository.dart';

enum SeedOutcome {
  /// The seed was written.
  imported,

  /// Nothing to do: a vault already exists, or this seed version is already in.
  skipped,

  /// The seed could not be read or written. The vault is left as it was and the app
  /// still works, empty.
  failed,
}

class SeedResult {
  const SeedResult(this.outcome, {this.cards = 0, this.error});

  final SeedOutcome outcome;
  final int cards;
  final Object? error;

  @override
  String toString() => 'SeedResult($outcome, cards: $cards, error: $error)';
}

/// Reads the bundled seed JSON.
typedef SeedJsonLoader = Future<String> Function();

/// Reads one seed media file by its path relative to the seed folder.
typedef SeedMediaLoader = Future<Uint8List> Function(String path);

/// Imports the bundled Guest Vault (spec 01 Requirement 6).
///
/// - **First run:** an empty database with no recorded seed version gets the seed, with
///   no registration step.
/// - **Rebasing:** every timestamp moves by `now - generatedAt`, so "3 days ago" is 3
///   days ago on any date and the expiring note always has about 8 minutes left.
/// - **Idempotent:** the seed version is recorded in `settings`; a second run is a no-op.
/// - **Never destructive:** nothing is deleted, ever (GR-03). [restore] writes the seed
///   items back over their own ids and leaves everything the user captured alone.
/// - **Resilient:** unreadable or corrupt seed data is a [SeedOutcome.failed], never a
///   crash, and a half-written import is rolled back.
class SeedImporter {
  SeedImporter({
    required this._db,
    required this._cards,
    required this._media,
    required this._settings,
    required this.loadJson,
    required this.loadMedia,
  });

  final VesperDatabase _db;
  final CardRepository _cards;
  final MediaStore _media;
  final SettingsRepository _settings;
  final SeedJsonLoader loadJson;
  final SeedMediaLoader loadMedia;

  /// The one Guest Vault memory that dissolves by itself: the parking spot.
  static const expiringNoteId = 'card_parking';

  /// How long the note has left when the Guest Vault is imported or reset.
  static const expiringNoteLifetime = Duration(minutes: 8);

  /// The first-run import. Skipped when the vault already has any card or a seed
  /// version recorded, so a returning user never gets sample data mixed into their own.
  Future<SeedResult> importIfEmpty() async {
    if (await _settings.get(SettingKeys.seedVersion) != null) {
      return const SeedResult(SeedOutcome.skipped);
    }
    if (await _cards.count() > 0) return const SeedResult(SeedOutcome.skipped);
    return _apply();
  }

  /// "Reset Guest Vault": puts every seed memory back as it was, with fresh ages.
  ///
  /// Sample memories that were edited, pinned, completed or allowed to expire return to
  /// their original state. Memories the user captured themselves are untouched.
  Future<SeedResult> restore() => _apply();

  Future<SeedResult> _apply() async {
    try {
      final raw = jsonDecode(await loadJson());
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('The seed is not a JSON object');
      }
      final importedAt = clock.now();
      // Everything moves by one amount, then the few memories a sample query depends on ("last
      // Tuesday", "earlier this month") are placed by the calendar (spec 04, task 12.1).
      final rebased = VaultSnapshot.fromJson(raw).rebasedTo(importedAt).anchoredTo(importedAt);
      // The note that fades away is pinned to the moment of import, not only to the
      // rebase: it always has exactly [expiringNoteLifetime] left, so the Ash Dissolve
      // happens on screen a few minutes after the first load (spec 03 task 8.1).
      final snapshot = rebased.copyWith(
        cards: [
          for (final c in rebased.cards)
            c.id == expiringNoteId
                ? c.copyWith(expiresAt: importedAt.toUtc().add(expiringNoteLifetime))
                : c,
        ],
      );

      // Media first: raw inputs reference it. Ids are content hashes, so a second import
      // stores nothing twice.
      final ids = <String, String>{};
      for (final entry in snapshot.media) {
        final ref = await _media.put(
          await loadMedia(entry.path),
          mime: entry.mime,
          width: entry.width,
          height: entry.height,
          durationSec: entry.durationSec,
        );
        ids[entry.id] = ref.id;
      }

      await _db.transaction(() async {
        for (final card in snapshot.cards) {
          await _cards.upsert(_withStoredMedia(card, ids));
        }
        for (final thread in snapshot.threads) {
          await _writeThread(thread);
        }
        for (final action in snapshot.actionItems) {
          await _writeAction(action);
        }
        for (final dossier in snapshot.dossiers) {
          await _writeDossier(dossier);
        }
        for (final notification in snapshot.notifications) {
          await _writeNotification(notification);
        }
        await _settings.set(SettingKeys.seedVersion, '${snapshot.seedVersion ?? 1}');
      });
      return SeedResult(SeedOutcome.imported, cards: snapshot.cards.length);
    } on Object catch (error, stack) {
      vesperLog('Guest Vault import failed, starting with an empty vault: $error\n$stack');
      // Drop media the failed import stored but no card references.
      try {
        await _media.deleteOrphans();
      } on Object catch (_) {}
      return SeedResult(SeedOutcome.failed, error: error);
    }
  }

  MemoryCard _withStoredMedia(MemoryCard card, Map<String, String> ids) => card.copyWith(
    rawInputs: [
      for (final r in card.rawInputs)
        r.mediaId == null ? r : r.copyWith(mediaId: ids[r.mediaId] ?? r.mediaId),
    ],
  );

  Future<void> _writeThread(MemoryThread t) {
    // One row per unordered pair: the smaller id is always `a` (schema CHECK).
    final a = t.sourceCardId.compareTo(t.targetCardId) < 0 ? t.sourceCardId : t.targetCardId;
    final b = a == t.sourceCardId ? t.targetCardId : t.sourceCardId;
    return _db
        .into(_db.threads)
        .insertOnConflictUpdate(
          ThreadsCompanion.insert(
            id: t.id,
            aId: a,
            bId: b,
            sourceCardId: t.sourceCardId,
            type: t.toJson()['relationshipType']! as String,
            explanation: Value(t.explanation),
            confidence: t.confidenceScore,
            createdAt: t.createdAt,
            quotes: Value(t.quotes?.toJson()),
            resolution: Value(
              t.resolution == null
                  ? null
                  : jsonDecode(jsonEncode(t.resolution!.toJson())) as Map<String, dynamic>,
            ),
          ),
        );
  }

  Future<void> _writeAction(ActionItem a) async {
    await _db
        .into(_db.actionItems)
        .insertOnConflictUpdate(
          ActionItemsCompanion.insert(
            id: a.id,
            sourceCardId: a.sourceCardId,
            title: a.title,
            contextSnippet: Value(a.contextSnippet),
            dueDate: Value(a.dueDate),
            dueGranularity: Value(a.dueGranularity?.name),
            status: a.status.name,
            snoozedUntil: Value(a.snoozedUntil),
            completedAt: Value(a.completedAt),
            isGoal: Value(a.isGoal),
            origin: a.origin.name,
            appliedCommandIds: a.appliedCommandIds,
            createdAt: a.createdAt,
            updatedAt: a.updatedAt,
          ),
        );
    await (_db.delete(_db.microSteps)..where((s) => s.actionItemId.equals(a.id))).go();
    for (final (index, step) in a.microSteps.indexed) {
      await _db
          .into(_db.microSteps)
          .insert(
            MicroStepsCompanion.insert(
              id: step.id,
              actionItemId: a.id,
              ord: index,
              title: step.title,
              minutes: Value(step.estimatedMinutes),
              slotStart: Value(step.scheduledSlot),
              completed: Value(step.completed),
            ),
          );
    }
  }

  Future<void> _writeDossier(PersonDossier d) async {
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
    for (final cardId in d.mentionedInCardIds) {
      await _db
          .into(_db.dossierMentions)
          .insert(DossierMentionsCompanion.insert(dossierId: d.id, cardId: cardId));
    }
  }

  Future<void> _writeNotification(NotificationEvent n) => _db
      .into(_db.notifications)
      .insertOnConflictUpdate(
        NotificationsCompanion.insert(
          id: n.id,
          type: n.toJson()['type']! as String,
          title: n.title,
          contextLine: n.contextLine,
          sourceCardId: n.sourceCardId,
          relatedCardIds: Value(n.relatedCardIds),
          scheduledFor: n.scheduledFor,
          read: Value(n.read),
          dedupeKey: Value(n.dedupeKey),
        ),
      );
}
