import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_repository.dart';
import '../db/vesper_database.dart';

/// What [DigestApplier.apply] did.
class ApplyOutcome {
  const ApplyOutcome({required this.failedSteps, this.childCardIds = const []});

  /// Steps that did not succeed: the card keeps them (and shows the retry icon).
  final List<DigestStep> failedSteps;

  /// The Brain Dump child cards created by this apply.
  final List<String> childCardIds;
}

/// Merges a [DigestResult] into its card (spec 02 task 6.4, Requirements 2.3, 5.2, 7.4).
///
/// The merge rules, all inside ONE transaction:
///
/// - **Raw inputs are never touched** (GR-04). Only derived fields are written, through
///   [CardRepository.writeDerived], which does not go near `raw_inputs`.
/// - Fields the user edited by hand (headline, tags) keep the user's value.
/// - A field the crew did not return keeps what the card had, so a partial result adds to
///   the card and never erases it.
/// - Scribe (and earlier Chronomancer) action items the user has not touched are replaced
///   by the Chronomancer's, after the client re-validates every date with the
///   deterministic [TemporalResolver]. An item the user touched (completed, snoozed,
///   dismissed, created, or changed by a command) stays exactly as it is.
/// - An expiry from the crew is accepted only when the capture's own words state an
///   explicit intent (GR-03). An expiry the card already has is never replaced.
/// - A table is kept only if it passes [TableValidator].
/// - Brain Dump children are created together with the master's update, and only once.
class DigestApplier {
  DigestApplier({required this.db, required this.cards, this.onOracle});

  final VesperDatabase db;
  final CardRepository cards;

  /// Called inside the transaction, after the card is stored, with the Oracle's output
  /// (contradictions, threads, dossier traits). It is called for every apply, with an empty
  /// [OracleResult] when the Oracle gave nothing, because the Memory Threads and People
  /// Dossiers also grow from the card's own embedding and entities (spec 04, tasks 6 to 8).
  final Future<void> Function(MemoryCard card, OracleResult oracle)? onOracle;

  /// Applies [result]. [requestedSteps] are the steps the request asked for: any of them
  /// that did not come back `ok` or `skipped` counts as failed. Returns null when the card
  /// no longer exists.
  Future<ApplyOutcome?> apply(
    DigestResult result, {
    required List<DigestStep> requestedSteps,
    bool brainDump = false,
  }) => cards.transaction(() async {
    final card = await cards.get(result.cardId);
    if (card == null) return null;

    final now = clock.now().toUtc();
    final offset = Duration(minutes: card.contextStamp.utcOffsetMinutes);
    final failedSteps = _failedSteps(card, result, requestedSteps);

    final transcript = result.transcriptSegments ?? card.transcriptSegments;
    final sourceText = [
      for (final r in card.rawInputs)
        if (r.kind == Modality.text && r.text != null) r.text!,
      for (final s in transcript ?? const <TranscriptSegment>[]) s.text,
    ].join('\n');

    final expiresAt =
        card.expiresAt ??
        ChronomancerValidation.validateExpiry(
          result.expiry,
          sourceText: sourceText,
          capturedAt: card.createdAt,
          utcOffset: offset,
        );

    final edited = card.userEdited;
    final embedding = _usable(result.embedding) ? result.embedding : null;
    final merged = card.copyWith(
      headline: (edited?.headline ?? false)
          ? card.headline
          : _nonBlank(result.headline) ?? card.headline,
      summary: _nonBlank(result.summary) ?? card.summary,
      topicTags: (edited?.tags ?? false)
          ? card.topicTags
          : (result.topicTags != null && result.topicTags!.isNotEmpty
                ? result.topicTags!
                : card.topicTags),
      entities: result.entities ?? card.entities,
      moodProfile: result.moodProfile ?? card.moodProfile,
      ocrText: result.ocrText ?? card.ocrText,
      visualDescription: result.visualDescription ?? card.visualDescription,
      visualMetadata: result.visualMetadata ?? card.visualMetadata,
      transcriptSegments: transcript,
      linkArchives: result.links ?? card.linkArchives,
      structuredTable: TableValidator.validate(result.structuredTable) ?? card.structuredTable,
      embedding: embedding,
      expiresAt: expiresAt,
      digestion: Digestion(
        status: DigestionStatus.indexed,
        mode: DigestionMode.remote,
        failedSteps: failedSteps,
        updatedAt: now,
      ),
    );
    await cards.writeDerived(merged);

    final actions = result.actionItems;
    if (actions != null) {
      await _replaceActionItems(card, actions, now: now, offset: offset);
    }

    final children = <String>[];
    final topics = result.brainDump?.topics;
    if (brainDump && topics != null) {
      children.addAll(await _createBrainDumpChildren(merged, topics, now: now));
    }

    await onOracle?.call(merged, result.oracle ?? const OracleResult());

    return ApplyOutcome(failedSteps: failedSteps, childCardIds: children);
  });

  // ------------------------------------------------------------------ failed steps

  /// Failures from earlier digests that this request did not retry, plus every requested
  /// step that did not come back `ok` or `skipped`.
  static List<DigestStep> _failedSteps(
    MemoryCard card,
    DigestResult result,
    List<DigestStep> requested,
  ) {
    final failed = <DigestStep>{
      for (final s in card.digestion.failedSteps)
        if (!requested.contains(s)) s,
      for (final s in requested)
        if (result.steps[s] != StepStatus.ok && result.steps[s] != StepStatus.skipped) s,
    };
    return [
      for (final s in DigestStep.values)
        if (failed.contains(s)) s,
    ];
  }

  // ------------------------------------------------------------------ action items

  Future<void> _replaceActionItems(
    MemoryCard card,
    List<ExtractedAction> extracted, {
    required DateTime now,
    required Duration offset,
  }) async {
    final existing = await (db.select(
      db.actionItems,
    )..where((a) => a.sourceCardId.equals(card.id))).get();

    bool touched(ActionItemRow a) =>
        a.origin == ActionOrigin.user.name ||
        a.status != ActionStatus.open.name ||
        a.snoozedUntil != null ||
        a.completedAt != null ||
        a.appliedCommandIds.isNotEmpty ||
        a.updatedAt != a.createdAt;

    final kept = existing.where(touched).toList();
    final replaceable = [
      for (final a in existing)
        if (!touched(a)) a.id,
    ];
    if (replaceable.isNotEmpty) {
      await (db.delete(db.actionItems)..where((a) => a.id.isIn(replaceable))).go();
    }

    final usedIds = {for (final a in kept) a.id};
    final keptTitles = {for (final a in kept) _norm(a.title)};
    var counter = 0;
    String nextId() {
      while (usedIds.contains('${card.id}_c$counter')) {
        counter++;
      }
      final id = '${card.id}_c$counter';
      usedIds.add(id);
      return id;
    }

    for (final raw in extracted) {
      final item = ChronomancerValidation.validateAction(
        raw,
        capturedAt: card.createdAt,
        utcOffset: offset,
      );
      final title = item.title.trim();
      if (title.isEmpty || !keptTitles.add(_norm(title))) continue;

      final id = nextId();
      await db
          .into(db.actionItems)
          .insert(
            ActionItemsCompanion.insert(
              id: id,
              sourceCardId: card.id,
              title: title.length > 200 ? title.substring(0, 200) : title,
              contextSnippet: Value(item.contextSnippet.trim()),
              dueDate: Value(item.dueDate),
              dueGranularity: Value(item.dueGranularity?.name),
              status: ActionStatus.open.name,
              isGoal: Value(item.isGoal ?? false),
              origin: ActionOrigin.chronomancer.name,
              appliedCommandIds: const [],
              createdAt: now,
              updatedAt: now,
            ),
          );
      final steps = (item.isGoal ?? false) ? item.microSteps ?? const <String>[] : const <String>[];
      for (final (index, step) in steps.where((s) => s.trim().isNotEmpty).take(5).indexed) {
        await db
            .into(db.microSteps)
            .insert(
              MicroStepsCompanion.insert(
                id: '${id}_s$index',
                actionItemId: id,
                ord: index,
                title: step.trim(),
              ),
            );
      }
    }
  }

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  // ------------------------------------------------------------------ Brain Dump

  /// One child per topic, each playing its slice of the unmodified master audio. Skipped
  /// when the master already has children (a re-divine never duplicates them).
  Future<List<String>> _createBrainDumpChildren(
    MemoryCard master,
    List<BrainDumpTopic> topics, {
    required DateTime now,
  }) async {
    final voice = master.rawInputs
        .where((r) => r.kind == Modality.audio && r.mediaId != null)
        .firstOrNull;
    if (voice == null) return const [];

    final existing = await (db.select(
      db.cards,
    )..where((c) => c.brainDumpParentId.equals(master.id))).get();
    if (existing.isNotEmpty) return const [];

    final plan = planBrainDump(
      topics: topics,
      segments: master.transcriptSegments ?? const [],
      totalSec: (voice.durationSec ?? 0).toDouble(),
    );

    final ids = <String>[];
    for (final (index, child) in plan.indexed) {
      final id = '${master.id}_b$index';
      final text = child.segments.map((s) => s.text).join(' ');
      await cards.upsert(
        MemoryCard(
          id: id,
          createdAt: master.createdAt,
          lastInteractedAt: master.createdAt,
          rawInputs: [
            RawInput(
              id: '${id}_r0',
              kind: Modality.audio,
              order: 0,
              mediaId: voice.mediaId,
              mime: voice.mime,
              durationSec: voice.durationSec,
              fileName: voice.fileName,
            ),
          ],
          modalities: const [Modality.audio],
          digestion: Digestion(status: DigestionStatus.indexed, updatedAt: now),
          headline: child.title.length > 120 ? child.title.substring(0, 120) : child.title,
          transcriptSegments: child.segments,
          contextStamp: master.contextStamp,
          topicTags: LocalHeuristics.keywords(text),
          expiresAt: master.expiresAt,
          brainDumpParentId: master.id,
          audioSlice: child.slice,
        ),
      );
      ids.add(id);
    }
    return ids;
  }

  // ------------------------------------------------------------------ helpers

  static String? _nonBlank(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

  static bool _usable(Embedding? e) =>
      e != null && e.vector.isNotEmpty && e.vector.length == e.dims;
}
