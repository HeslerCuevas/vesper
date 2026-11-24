// kiri_check generators for every Vesper entity.
//
// Every generator produces values that satisfy the Draft-07 contracts in
// /contracts (ids, lengths, enums, required-by-kind raw input fields, contradiction
// quotes, dossier mention counts...), so properties can also assert that model JSON
// always conforms. Edge cases are built in: empty strings, unicode, zero-ish and
// boundary numbers, equal timestamps and leap days.
import 'package:kiri_check/kiri_check.dart';
import 'package:vesper_core/vesper_core.dart';

// ---------------------------------------------------------------- primitives

const _idChars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-';

/// Text with ASCII, accents, typographic punctuation, CJK and an emoji (surrogate pair).
final _textChars = CharacterSet.fromCharacters(
  'abcdefghijklmnopqrstuvwxyz ABCDEFGHIJ 0123456789 .,:;!?\'"-_/()[]{}\n'
  'áéíóúñü“”‘’—…€°·中文👻',
);

Arbitrary<T?> nullable<T>(Arbitrary<T> a) =>
    combine2(integer(min: 0, max: 3), a).map((p) => p.$1 == 0 ? null : p.$2);

Arbitrary<String> idArb() =>
    string(minLength: 1, maxLength: 24, characterSet: CharacterSet.fromCharacters(_idChars));

Arbitrary<String> textArb({int minLength = 0, int maxLength = 80}) =>
    string(minLength: minLength, maxLength: maxLength, characterSet: _textChars);

Arbitrary<String> wordArb({int maxLength = 40}) => string(
  minLength: 1,
  maxLength: maxLength,
  characterSet: CharacterSet.fromCharacters('abcdefghijklmnopqrstuvwxyz áéñ'),
);

/// UTC instants between 2020 and 2030 at microsecond precision, plus fixed edge
/// cases (epoch-ish boundary, a leap day, DST changeover dates).
Arbitrary<DateTime> instantArb() {
  final min = DateTime.utc(2020).microsecondsSinceEpoch;
  final max = DateTime.utc(2030).microsecondsSinceEpoch;
  final edges = [
    DateTime.utc(2024, 2, 29, 23, 59, 59, 999, 999),
    DateTime.utc(2026, 3, 8, 7),
    DateTime.utc(2026, 11, 1, 6),
    DateTime.utc(2026, 12, 4, 22),
  ];
  return combine2(integer(min: 0, max: 9), integer(min: min, max: max)).map(
    (p) => p.$1 == 0
        ? edges[p.$2 % edges.length]
        : DateTime.fromMicrosecondsSinceEpoch(p.$2, isUtc: true),
  );
}

Arbitrary<double> seconds({double max = 600}) =>
    float(min: 0, max: max, nan: false, infinity: false);

Arbitrary<double> unit() => float(min: 0, max: 1, nan: false, infinity: false);

Arbitrary<String> hexArb() => integer(
  min: 0,
  max: 0xFFFFFF,
).map((v) => '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}');

Arbitrary<String> httpUrlArb() =>
    combine2(constantFrom(['http', 'https']), idArb()).map((p) => '${p.$1}://example.com/${p.$2}');

Arbitrary<String> mimeArb(String type) =>
    constantFrom(['png', 'jpeg', 'webp', 'mp4', 'webm', 'pdf', 'x-m4a']).map((s) => '$type/$s');

Arbitrary<List<T>> uniqueList<T>(Arbitrary<T> a, {int minLength = 0, required int maxLength}) =>
    list(a, minLength: minLength, maxLength: maxLength, unique: true);

// ---------------------------------------------------------------- common.dart

Arbitrary<Entity> entityArb() => combine3(
  constantFrom(EntityType.values),
  wordArb(),
  nullable(textArb(maxLength: 30)),
).map((p) => Entity(type: p.$1, name: p.$2, value: p.$3));

Arbitrary<ContextStamp> contextStampArb() =>
    combine7(
      nullable(wordArb()),
      nullable(constantFrom(WeatherCondition.values)),
      nullable(float(min: -90, max: 60, nan: false, infinity: false)),
      constantFrom(DayOfWeek.values),
      combine2(integer(min: 0, max: 23), integer(min: 0, max: 59)),
      integer(min: -840, max: 840),
      nullable(constantFrom(['America/Santo_Domingo', 'Europe/Madrid', 'UTC', 'Asia/Kolkata'])),
    ).map(
      (p) => ContextStamp(
        locationName: p.$1,
        weatherCondition: p.$2,
        tempC: p.$3,
        dayOfWeek: p.$4,
        timeOfDay: '${p.$5.$1.toString().padLeft(2, '0')}:${p.$5.$2.toString().padLeft(2, '0')}',
        utcOffsetMinutes: p.$6,
        timezone: p.$7,
      ),
    );

Arbitrary<MoodProfile> moodArb() => combine2(
  constantFrom(Vibe.values),
  uniqueList(constantFrom(Vibe.values), maxLength: 5),
).map((p) => MoodProfile(primaryVibe: p.$1, tags: p.$2));

Arbitrary<VisualMetadata> visualArb() =>
    combine4(
      list(wordArb(), maxLength: 8),
      list(hexArb(), maxLength: 8),
      nullable(list(unit(), maxLength: 8)),
      list(wordArb(), maxLength: 12),
    ).map(
      (p) => VisualMetadata(
        dominantColors: p.$1,
        hexPalette: p.$2,
        paletteShares: p.$3,
        layoutTags: p.$4,
      ),
    );

Arbitrary<TranscriptSegment> segmentArb() => combine3(
  textArb(),
  seconds(),
  seconds(),
).map((p) => TranscriptSegment(text: p.$1, startSec: p.$2, endSec: p.$3));

Arbitrary<StructuredTable> tableArb() =>
    combine2(integer(min: 2, max: 6), integer(min: 2, max: 8)).flatMap(
      (dims) => combine2(
        list(textArb(maxLength: 12), minLength: dims.$1, maxLength: dims.$1),
        list(
          list(textArb(maxLength: 12), minLength: dims.$1, maxLength: dims.$1),
          minLength: dims.$2,
          maxLength: dims.$2,
        ),
      ).map((p) => StructuredTable(headers: p.$1, rows: p.$2)),
    );

Arbitrary<AudioSlice> audioSliceArb() =>
    combine2(seconds(), seconds()).map((p) => AudioSlice(startSec: p.$1, endSec: p.$2));

Arbitrary<NeighborSummary> neighborArb() =>
    combine5(
      idArb(),
      textArb(maxLength: 60),
      nullable(textArb(maxLength: 200)),
      instantArb(),
      nullable(list(entityArb(), maxLength: 4)),
    ).map(
      (p) =>
          NeighborSummary(id: p.$1, headline: p.$2, summary: p.$3, createdAt: p.$4, entities: p.$5),
    );

// ---------------------------------------------------------------- memory_card.dart

/// A raw input whose required fields match its kind (contract `allOf` rules).
Arbitrary<RawInput> rawInputArb() =>
    combine7(
      idArb(),
      constantFrom(Modality.values),
      integer(min: 0, max: 11),
      textArb(maxLength: 200),
      idArb(),
      float(min: 0.1, max: 600, nan: false, infinity: false),
      httpUrlArb(),
    ).map((p) {
      final (id, kind, order, text, mediaId, duration, url) = p;
      return switch (kind) {
        Modality.text => RawInput(id: id, kind: kind, order: order, text: text),
        Modality.audio => RawInput(
          id: id,
          kind: kind,
          order: order,
          mediaId: mediaId,
          mime: 'audio/mp4',
          durationSec: duration,
        ),
        Modality.image => RawInput(
          id: id,
          kind: kind,
          order: order,
          mediaId: mediaId,
          mime: 'image/png',
        ),
        Modality.file => RawInput(
          id: id,
          kind: kind,
          order: order,
          mediaId: mediaId,
          mime: 'application/pdf',
          fileName: '$mediaId.pdf',
        ),
        Modality.url => RawInput(id: id, kind: kind, order: order, sourceUrl: url),
      };
    });

Arbitrary<Digestion> digestionArb() => combine4(
  constantFrom(DigestionStatus.values),
  constantFrom(DigestionMode.values),
  uniqueList(constantFrom(DigestStep.values), maxLength: 7),
  nullable(instantArb()),
).map((p) => Digestion(status: p.$1, mode: p.$2, failedSteps: p.$3, updatedAt: p.$4));

Arbitrary<LinkArchive> linkArchiveArb() =>
    combine6(
      httpUrlArb(),
      nullable(textArb(maxLength: 60)),
      nullable(httpUrlArb()),
      nullable(httpUrlArb()),
      nullable(textArb(maxLength: 300)),
      list(textArb(maxLength: 60), maxLength: 3),
    ).map(
      (p) => LinkArchive(
        url: p.$1,
        title: p.$2,
        faviconUrl: p.$3,
        previewImageUrl: p.$4,
        snapshotText: p.$5,
        bullets: p.$6,
      ),
    );

Arbitrary<Embedding> embeddingArb() => list(
  float(min: -1, max: 1, nan: false, infinity: false),
  minLength: 256,
  maxLength: 256,
).map((v) => Embedding(model: 'amazon.titan-embed-text-v2:0', dims: 256, vector: v));

Arbitrary<UserEdited> userEditedArb() =>
    combine2(boolean(), boolean()).map((p) => UserEdited(headline: p.$1, tags: p.$2));

/// Derived (AI) fields of a card, generated independently of the raw inputs.
typedef _Derived = (
  String?,
  String?,
  List<TranscriptSegment>?,
  String?,
  String?,
  StructuredTable?,
  VisualMetadata?,
  List<LinkArchive>?,
);

Arbitrary<_Derived> _derivedArb() => combine8(
  nullable(textArb(maxLength: 120)),
  nullable(textArb(maxLength: 300)),
  nullable(list(segmentArb(), maxLength: 4)),
  nullable(textArb(maxLength: 300)),
  nullable(textArb(maxLength: 200)),
  nullable(tableArb()),
  nullable(visualArb()),
  nullable(list(linkArchiveArb(), maxLength: 3)),
);

Arbitrary<MemoryCard> memoryCardArb() =>
    combine8(
      combine4(idArb(), instantArb(), instantArb(), boolean()),
      list(rawInputArb(), minLength: 1, maxLength: 4),
      digestionArb(),
      _derivedArb(),
      contextStampArb(),
      combine4(
        nullable(moodArb()),
        uniqueList(wordArb(), maxLength: 8),
        list(entityArb(), maxLength: 6),
        // Embeddings are large; generate them on 1 in 6 cards.
        combine2(integer(min: 0, max: 5), embeddingArb()).map((p) => p.$1 == 0 ? p.$2 : null),
      ),
      combine3(nullable(instantArb()), nullable(idArb()), nullable(audioSliceArb())),
      nullable(userEditedArb()),
    ).map((p) {
      final (head, raws, digestion, d, stamp, meta, tail, edited) = p;
      return MemoryCard(
        id: head.$1,
        createdAt: head.$2,
        lastInteractedAt: head.$3,
        isPinned: head.$4,
        rawInputs: raws,
        modalities: {for (final r in raws) r.kind}.toList(),
        digestion: digestion,
        headline: d.$1,
        summary: d.$2,
        transcriptSegments: d.$3,
        ocrText: d.$4,
        visualDescription: d.$5,
        structuredTable: d.$6,
        visualMetadata: d.$7,
        linkArchives: d.$8,
        contextStamp: stamp,
        moodProfile: meta.$1,
        topicTags: meta.$2,
        entities: meta.$3,
        embedding: meta.$4,
        expiresAt: tail.$1,
        brainDumpParentId: tail.$2,
        audioSlice: tail.$3,
        userEdited: edited,
      );
    });

// ---------------------------------------------------------------- memory_thread.dart

Arbitrary<MemoryThread> memoryThreadArb() =>
    combine7(
      combine3(idArb(), idArb(), idArb()),
      constantFrom(RelationshipType.values),
      textArb(maxLength: 200),
      unit(),
      instantArb(),
      combine2(textArb(minLength: 1, maxLength: 60), textArb(minLength: 1, maxLength: 60)),
      nullable(
        combine3(
          constantFrom(ResolutionState.values),
          nullable(textArb(maxLength: 80)),
          instantArb(),
        ),
      ),
    ).map((p) {
      final (ids, type, explanation, confidence, createdAt, spans, resolution) = p;
      final isContradiction = type == RelationshipType.contradiction;
      return MemoryThread(
        id: ids.$1,
        sourceCardId: ids.$2,
        targetCardId: ids.$3,
        relationshipType: type,
        explanation: explanation,
        // Contracts require contradiction confidence >= 0.7 (false positives are worse than misses).
        confidenceScore: isContradiction ? 0.7 + confidence * 0.3 : confidence,
        createdAt: createdAt,
        quotes: isContradiction ? ThreadQuotes(sourceSpan: spans.$1, targetSpan: spans.$2) : null,
        resolution: resolution == null
            ? null
            : ThreadResolution(state: resolution.$1, note: resolution.$2, at: resolution.$3),
      );
    });

// ---------------------------------------------------------------- action_item.dart

Arbitrary<MicroStep> microStepArb() => combine4(
  idArb(),
  textArb(minLength: 1, maxLength: 80),
  nullable(instantArb()),
  boolean(),
).map((p) => MicroStep(id: p.$1, title: p.$2, scheduledSlot: p.$3, completed: p.$4));

Arbitrary<ActionItem> actionItemArb() =>
    combine8(
      combine3(idArb(), idArb(), textArb(minLength: 1, maxLength: 120)),
      textArb(maxLength: 200),
      combine2(nullable(instantArb()), nullable(constantFrom(DueGranularity.values))),
      constantFrom(ActionStatus.values),
      combine2(nullable(instantArb()), nullable(instantArb())),
      combine2(boolean(), list(microStepArb(), maxLength: 5)),
      combine2(constantFrom(ActionOrigin.values), list(idArb(), maxLength: 6)),
      combine2(instantArb(), instantArb()),
    ).map((p) {
      final (ids, snippet, due, status, times, goal, origin, stamps) = p;
      return ActionItem(
        id: ids.$1,
        sourceCardId: ids.$2,
        title: ids.$3,
        contextSnippet: snippet,
        dueDate: due.$1,
        dueGranularity: due.$2,
        status: status,
        snoozedUntil: times.$1,
        completedAt: times.$2,
        isGoal: goal.$1,
        microSteps: goal.$2,
        origin: origin.$1,
        appliedCommandIds: origin.$2,
        createdAt: stamps.$1,
        updatedAt: stamps.$2,
      );
    });

// ---------------------------------------------------------------- dossiers & notifications

Arbitrary<PersonDossier> personDossierArb() =>
    combine6(
      idArb(),
      wordArb(maxLength: 60),
      uniqueList(wordArb(maxLength: 30), maxLength: 4),
      list(
        combine2(
          textArb(minLength: 1, maxLength: 80),
          idArb(),
        ).map((p) => DossierTrait(text: p.$1, sourceCardId: p.$2)),
        maxLength: 5,
      ),
      combine2(
        // Unique by construction: kiri_check's `unique: true` deduplicates after generation,
        // which shrank [a, a] to [a] and broke the 2-mention minimum (found by this suite).
        list(
          idArb(),
          minLength: 2,
          maxLength: 8,
        ).map((ids) => [for (var i = 0; i < ids.length; i++) '${ids[i]}_$i']),
        uniqueList(idArb(), maxLength: 4),
      ),
      instantArb(),
    ).map(
      (p) => PersonDossier(
        id: p.$1,
        name: p.$2,
        aliases: p.$3,
        aggregatedTraits: p.$4,
        mentionedInCardIds: p.$5.$1,
        openActionItemIds: p.$5.$2,
        lastUpdatedAt: p.$6,
      ),
    );

Arbitrary<NotificationEvent> notificationArb() =>
    combine7(
      idArb(),
      constantFrom(NotificationType.values),
      combine2(textArb(minLength: 1, maxLength: 80), textArb(minLength: 1, maxLength: 120)),
      idArb(),
      nullable(uniqueList(idArb(), maxLength: 5)),
      instantArb(),
      combine2(boolean(), nullable(textArb(maxLength: 40))),
    ).map(
      (p) => NotificationEvent(
        id: p.$1,
        type: p.$2,
        title: p.$3.$1,
        contextLine: p.$3.$2,
        sourceCardId: p.$4,
        relatedCardIds: p.$5,
        scheduledFor: p.$6,
        read: p.$7.$1,
        dedupeKey: p.$7.$2,
      ),
    );

// ---------------------------------------------------------------- digest.dart

Arbitrary<String> sha256Arb() => list(
  integer(min: 0, max: 15),
  minLength: 64,
  maxLength: 64,
).map((ds) => ds.map((d) => d.toRadixString(16)).join());

Arbitrary<DigestRequest> digestRequestArb() =>
    combine8(
      combine3(idArb(), sha256Arb(), instantArb()),
      combine2(
        nullable(constantFrom(['America/Santo_Domingo', 'UTC'])),
        integer(min: -840, max: 840),
      ),
      uniqueList(constantFrom(Modality.values), minLength: 1, maxLength: 5),
      nullable(textArb(maxLength: 300)),
      uniqueList(httpUrlArb(), maxLength: 4),
      list(
        combine3(
          idArb(),
          constantFrom(MediaKind.values),
          mimeArb('image'),
        ).map((p) => MediaKey(key: 'uploads/${p.$1}', kind: p.$2, mime: p.$3)),
        maxLength: 4,
      ),
      nullable(
        combine3(
          idArb(),
          float(min: 0.5, max: 600, nan: false, infinity: false),
          boolean(),
        ).map((p) => AudioRef(key: 'uploads/${p.$1}.m4a', durationSec: p.$2, brainDump: p.$3)),
      ),
      combine2(
        list(neighborArb(), maxLength: 5),
        uniqueList(constantFrom(DigestStep.values), minLength: 1, maxLength: 7),
      ),
    ).map((p) {
      final (head, tz, modalities, text, urls, media, audio, tail) = p;
      return DigestRequest(
        cardId: head.$1,
        contentHash: head.$2,
        capturedAt: head.$3,
        timezone: tz.$1,
        utcOffsetMinutes: tz.$2,
        modalities: modalities,
        text: text,
        urls: urls,
        mediaKeys: media,
        audio: audio,
        neighbors: tail.$1,
        steps: tail.$2,
      );
    });

Arbitrary<OracleResult> oracleArb() => combine3(
  list(
    combine5(
      idArb(),
      unit(),
      textArb(minLength: 1, maxLength: 60),
      textArb(minLength: 1, maxLength: 60),
      textArb(maxLength: 80),
    ).map(
      (p) => OracleContradiction(
        targetCardId: p.$1,
        confidence: p.$2,
        newSpan: p.$3,
        oldSpan: p.$4,
        explanation: p.$5,
      ),
    ),
    maxLength: 3,
  ),
  list(
    combine2(
      idArb(),
      textArb(maxLength: 80),
    ).map((p) => OracleThread(targetCardId: p.$1, explanation: p.$2)),
    maxLength: 3,
  ),
  list(
    combine2(
      wordArb(),
      textArb(minLength: 1, maxLength: 80),
    ).map((p) => OracleTrait(personName: p.$1, text: p.$2)),
    maxLength: 3,
  ),
).map((p) => OracleResult(contradictions: p.$1, threads: p.$2, dossierTraits: p.$3));

Arbitrary<ExtractedAction> extractedActionArb() =>
    combine5(
      textArb(minLength: 1, maxLength: 80),
      textArb(maxLength: 120),
      nullable(instantArb()),
      nullable(constantFrom(DueGranularity.values)),
      combine2(
        nullable(boolean()),
        nullable(list(textArb(minLength: 1, maxLength: 40), minLength: 3, maxLength: 5)),
      ),
    ).map(
      (p) => ExtractedAction(
        title: p.$1,
        contextSnippet: p.$2,
        dueDate: p.$3,
        dueGranularity: p.$4,
        isGoal: p.$5.$1,
        microSteps: p.$5.$2,
      ),
    );

Arbitrary<DigestResult> digestResultArb() =>
    combine8(
      combine3(idArb(), idArb(), constantFrom(JobStatus.values)),
      map(constantFrom(DigestStep.values), constantFrom(StepStatus.values), maxLength: 7),
      combine4(
        nullable(textArb(maxLength: 120)),
        nullable(textArb(maxLength: 300)),
        nullable(uniqueList(wordArb(), maxLength: 8)),
        nullable(list(entityArb(), maxLength: 4)),
      ),
      combine4(
        nullable(moodArb()),
        nullable(textArb(maxLength: 200)),
        nullable(textArb(maxLength: 200)),
        nullable(visualArb()),
      ),
      combine3(
        nullable(list(segmentArb(), maxLength: 4)),
        nullable(
          list(
            combine2(
              textArb(minLength: 1, maxLength: 60),
              seconds(),
            ).map((p) => BrainDumpTopic(title: p.$1, boundarySec: p.$2)),
            minLength: 1,
            maxLength: 5,
          ).map((t) => BrainDumpTopics(topics: t)),
        ),
        nullable(tableArb()),
      ),
      combine3(
        nullable(list(linkArchiveArb(), maxLength: 2)),
        nullable(list(extractedActionArb(), maxLength: 3)),
        nullable(
          combine2(
            instantArb(),
            textArb(minLength: 1, maxLength: 40),
          ).map((p) => ExpiryProposal(expiresAt: p.$1, sourceSpan: p.$2)),
        ),
      ),
      nullable(oracleArb()),
      nullable(
        combine2(
          constantFrom(DigestErrorCode.values),
          textArb(maxLength: 120),
        ).map((p) => DigestError(code: p.$1, message: p.$2)),
      ),
    ).map((p) {
      final (head, steps, a, b, c, d, oracle, error) = p;
      return DigestResult(
        jobId: head.$1,
        cardId: head.$2,
        status: head.$3,
        steps: steps,
        headline: a.$1,
        summary: a.$2,
        topicTags: a.$3,
        entities: a.$4,
        moodProfile: b.$1,
        ocrText: b.$2,
        visualDescription: b.$3,
        visualMetadata: b.$4,
        transcriptSegments: c.$1,
        brainDump: c.$2,
        structuredTable: c.$3,
        links: d.$1,
        actionItems: d.$2,
        expiry: d.$3,
        oracle: oracle,
        error: error,
      );
    });

// ---------------------------------------------------------------- vault_snapshot.dart

Arbitrary<MediaEntry> mediaEntryArb() =>
    combine6(
      idArb(),
      mimeArb('image'),
      idArb(),
      nullable(sha256Arb()),
      nullable(combine2(integer(min: 1, max: 4096), integer(min: 1, max: 4096))),
      nullable(float(min: 0.1, max: 600, nan: false, infinity: false)),
    ).map(
      (p) => MediaEntry(
        id: p.$1,
        mime: p.$2,
        path: 'media/${p.$3}',
        sha256: p.$4,
        width: p.$5?.$1,
        height: p.$5?.$2,
        durationSec: p.$6,
      ),
    );

Arbitrary<VaultSnapshot> vaultSnapshotArb() =>
    combine8(
      instantArb(),
      nullable(integer(min: 1, max: 50)),
      list(memoryCardArb(), maxLength: 3),
      list(memoryThreadArb(), maxLength: 3),
      list(actionItemArb(), maxLength: 3),
      list(personDossierArb(), maxLength: 2),
      list(notificationArb(), maxLength: 2),
      list(mediaEntryArb(), maxLength: 3),
    ).map(
      (p) => VaultSnapshot(
        generatedAt: p.$1,
        seedVersion: p.$2,
        cards: p.$3,
        threads: p.$4,
        actionItems: p.$5,
        dossiers: p.$6,
        notifications: p.$7,
        media: p.$8,
      ),
    );
