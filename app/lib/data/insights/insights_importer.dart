import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_repository.dart';
import '../db/vesper_database.dart';
import '../dossiers/dossier_service.dart';
import '../notifications/notification_scheduler.dart';
import '../threads/contradiction_ingest.dart';
import '../threads/thread_weaver.dart';

/// What an import did, in counts (spec 06, Requirement 5.3).
class InsightsImportReport {
  const InsightsImportReport({
    this.threads = 0,
    this.contradictions = 0,
    this.dossierTraits = 0,
    this.serendipity = 0,
    this.echoes = 0,
    this.unknownCards = 0,
    this.notApplied = 0,
  });

  final int threads;
  final int contradictions;
  final int dossierTraits;
  final int serendipity;
  final int echoes;

  /// Entries skipped because a card they point at is not in this vault.
  final int unknownCards;

  /// Entries skipped because the vault already has them, or its own rules refuse them: a
  /// duplicate pair, a full card, quotes that are not in the cards, a person the card does not
  /// mention.
  final int notApplied;

  int get imported => threads + contradictions + dossierTraits + serendipity + echoes;
  int get skipped => unknownCards + notApplied;

  /// "Imported 12 threads, 1 contradiction, 4 dossier traits." Parts that are zero are left
  /// out; with nothing to import it says so.
  String get summary {
    String part(int n, String one, String many) => '$n ${n == 1 ? one : many}';
    final parts = [
      if (threads > 0) part(threads, 'thread', 'threads'),
      if (contradictions > 0) part(contradictions, 'contradiction', 'contradictions'),
      if (dossierTraits > 0) part(dossierTraits, 'dossier trait', 'dossier traits'),
      if (serendipity > 0) part(serendipity, 'serendipity pair', 'serendipity pairs'),
      if (echoes > 0) part(echoes, 'Memory Echo', 'Memory Echoes'),
    ];
    final headline = parts.isEmpty ? 'Nothing new to import.' : 'Imported ${parts.join(', ')}.';
    return [
      headline,
      if (unknownCards > 0)
        'Skipped $unknownCards that point at memories this vault does not have.',
      if (notApplied > 0) '$notApplied were already here or did not fit.',
    ].join(' ');
  }

  @override
  bool operator ==(Object other) =>
      other is InsightsImportReport &&
      other.threads == threads &&
      other.contradictions == contradictions &&
      other.dossierTraits == dossierTraits &&
      other.serendipity == serendipity &&
      other.echoes == echoes &&
      other.unknownCards == unknownCards &&
      other.notApplied == notApplied;

  @override
  int get hashCode => Object.hash(
    threads,
    contradictions,
    dossierTraits,
    serendipity,
    echoes,
    unknownCards,
    notApplied,
  );

  @override
  String toString() => 'InsightsImportReport($summary)';
}

/// Brings the Seance Crew's `.vesper-insights.json` into the vault (spec 06, task 3.2).
///
/// 1. The file is checked against the contract ([InsightsFile.parse]); a bad file changes
///    nothing and throws [InsightsFormatException].
/// 2. Every entry that points at a card this vault does not have is skipped.
/// 3. The rest is applied through the same code that digestion uses: [ThreadWeaver] for
///    semantic links and serendipity pairs, [ContradictionIngest] for contradictions (which
///    re-checks that both quotes really occur in their cards), [DossierService] (and so
///    `DossierBuilder`) for traits, and [NotificationScheduler] for Memory Echo alerts.
///
/// It is additive and idempotent: it only inserts, never touches a card, a raw input, an
/// edited headline or tag, a thread the person resolved or a dossier's name, and importing the
/// same file again adds nothing.
class InsightsImporter {
  InsightsImporter({
    required VesperDatabase database,
    required this._cards,
    required this._weaver,
    required this._contradictions,
    required this._dossiers,
    required this._notifications,
  }) : _db = database;

  final VesperDatabase _db;
  final CardRepository _cards;
  final ThreadWeaver _weaver;
  final ContradictionIngest _contradictions;
  final DossierService _dossiers;
  final NotificationScheduler _notifications;

  /// Reads [text] and imports it. Throws [InsightsFormatException] when it breaks the contract.
  Future<InsightsImportReport> importText(String text, {DateTime? now}) async =>
      importFile(InsightsFile.parse(text), now: now);

  Future<InsightsImportReport> importFile(InsightsFile file, {DateTime? now}) async {
    final at = (now ?? clock.now()).toUtc();
    final known = await _cardIds();
    var unknown = 0;
    var notApplied = 0;
    bool has(String id) => known.contains(id);

    var threads = 0;
    for (final t in file.threads) {
      if (!has(t.sourceCardId) || !has(t.targetCardId)) {
        unknown++;
        continue;
      }
      switch (await _weaver.importThread(t)) {
        case ThreadImport.added:
          threads++;
        case ThreadImport.duplicate || ThreadImport.full || ThreadImport.invalid:
          notApplied++;
      }
    }

    var contradictions = 0;
    for (final t in file.contradictions) {
      if (!has(t.sourceCardId) || !has(t.targetCardId)) {
        unknown++;
        continue;
      }
      if (await _hasContradiction(t.sourceCardId, t.targetCardId)) {
        notApplied++; // a contradiction already open, dismissed or resolved is left alone
        continue;
      }
      final quotes = t.quotes;
      final source = await _cards.get(t.sourceCardId);
      if (quotes == null || source == null) {
        notApplied++;
        continue;
      }
      final stored = await _contradictions.apply(
        source,
        OracleResult(
          contradictions: [
            OracleContradiction(
              targetCardId: t.targetCardId,
              confidence: t.confidenceScore,
              newSpan: quotes.sourceSpan,
              oldSpan: quotes.targetSpan,
              explanation: t.explanation,
            ),
          ],
        ),
      );
      if (stored.isEmpty) {
        notApplied++; // the quotes are not in the cards, or the confidence is too low
      } else {
        contradictions++;
      }
    }

    final proposals = <TraitProposal>[];
    for (final t in file.dossierTraits) {
      if (!has(t.sourceCardId)) {
        unknown++;
        continue;
      }
      proposals.add(
        TraitProposal(personName: t.personName, text: t.text, sourceCardId: t.sourceCardId),
      );
    }
    final dossierTraits = await _dossiers.addTraits(proposals);
    notApplied += proposals.length - dossierTraits;

    var serendipity = 0;
    for (final t in file.serendipity) {
      if (!has(t.sourceCardId) || !has(t.targetCardId)) {
        unknown++;
        continue;
      }
      switch (await _weaver.importThread(t)) {
        case ThreadImport.added:
          serendipity++;
        case ThreadImport.duplicate || ThreadImport.full || ThreadImport.invalid:
          notApplied++;
      }
    }

    var echoes = 0;
    for (final e in file.echoes) {
      final cards = [
        for (final id in e.cardIds)
          if (has(id)) id,
      ];
      if (cards.isEmpty) {
        unknown++;
        continue;
      }
      final alert = await _notifications.deliver(
        // The same file imported again stores nothing: the key names the file and the digest.
        dedupeKey: 'insights:echo:${file.generatedAt.toIso8601String()}:${cards.join(',')}',
        type: NotificationType.resurfaceDigest,
        title: e.title,
        contextLine: e.contextLine,
        sourceCardId: cards.first,
        relatedCardIds: cards,
        now: at,
      );
      if (alert == null) {
        notApplied++;
      } else {
        echoes++;
      }
    }

    // New threads and traits change what the planner may say; recompute is idempotent.
    await _notifications.recompute(now: at);

    return InsightsImportReport(
      threads: threads,
      contradictions: contradictions,
      dossierTraits: dossierTraits,
      serendipity: serendipity,
      echoes: echoes,
      unknownCards: unknown,
      notApplied: notApplied,
    );
  }

  Future<Set<String>> _cardIds() async => {
    for (final row in await (_db.selectOnly(_db.cards)..addColumns([_db.cards.id])).get())
      row.read(_db.cards.id)!,
  };

  Future<bool> _hasContradiction(String x, String y) async {
    final a = x.compareTo(y) < 0 ? x : y;
    final b = a == x ? y : x;
    final row =
        await (_db.select(_db.threads)
              ..where((t) => t.aId.equals(a) & t.bId.equals(b) & t.type.equals('contradiction')))
            .getSingleOrNull();
    return row != null;
  }
}
