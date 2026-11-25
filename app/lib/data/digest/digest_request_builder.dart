import 'package:vesper_core/vesper_core.dart';

import 'outbox_repository.dart';

/// Builds the `POST /v1/digest` body from a stored card (spec 02 design, Data contracts).
abstract final class DigestRequestBuilder {
  /// The shortest provisional text worth a `/v1/embed` lookup. Below this there is nothing
  /// to find neighbors with, and the backend rejects blank input outright.
  static const minEmbedTextChars = 10;

  /// `/v1/embed` accepts at most 8000 characters.
  static const maxEmbedTextChars = 8000;

  static const _maxUrls = 12;
  static const _maxText = 50000;

  /// The text of a capture before any digestion: its typed or pasted text, in order.
  /// Empty for a voice-only or image-only capture.
  static String provisionalText(MemoryCard card) => [
    for (final r in card.rawInputs)
      if (r.kind == Modality.text && (r.text?.trim().isNotEmpty ?? false)) r.text!.trim(),
  ].join('\n\n');

  /// What to embed for the neighbor lookup, or null when the empty-text guard says to
  /// skip the call (Requirement 9.6): the trimmed text has fewer than
  /// [minEmbedTextChars] characters. Titan V2 is never sent an empty or whitespace-only
  /// string.
  static String? embedTextFor(MemoryCard card) {
    final text = provisionalText(card).trim();
    if (text.length < minEmbedTextChars) return null;
    return text.length > maxEmbedTextChars ? text.substring(0, maxEmbedTextChars) : text;
  }

  /// The media this card needs uploaded before the digest request: every image and file,
  /// plus the voice clip, in order.
  static List<RawInput> mediaInputs(MemoryCard card) => [
    for (final r in card.rawInputs)
      if (r.mediaId != null &&
          (r.kind == Modality.image || r.kind == Modality.file || r.kind == Modality.audio))
        r,
  ];

  static MediaKind mediaKindOf(Modality kind) => switch (kind) {
    Modality.image => MediaKind.image,
    Modality.audio => MediaKind.audio,
    _ => MediaKind.file,
  };

  /// [uploadedKeys] maps a media id to the object key it was uploaded to; every media
  /// input must have one.
  static DigestRequest build(
    MemoryCard card,
    OutboxJob job, {
    required Map<String, String> uploadedKeys,
    required bool brainDump,
    required List<NeighborSummary> neighbors,
  }) {
    final text = provisionalText(card);
    final media = mediaInputs(card);
    final voice = media.where((r) => r.kind == Modality.audio).firstOrNull;

    return DigestRequest(
      cardId: card.id,
      contentHash: job.contentHash,
      capturedAt: card.createdAt,
      timezone: card.contextStamp.timezone,
      utcOffsetMinutes: card.contextStamp.utcOffsetMinutes,
      modalities: card.modalities.isEmpty ? [Modality.text] : card.modalities,
      text: text.isEmpty ? null : (text.length > _maxText ? text.substring(0, _maxText) : text),
      urls: _urls(card, text),
      mediaKeys: [
        for (final r in media)
          if (r.kind != Modality.audio)
            MediaKey(
              key: uploadedKeys[r.mediaId]!,
              kind: mediaKindOf(r.kind),
              mime: MediaMime.normalize(r.mime ?? 'application/octet-stream'),
            ),
      ],
      audio: voice == null
          ? null
          : AudioRef(
              key: uploadedKeys[voice.mediaId]!,
              durationSec: (voice.durationSec ?? 0.1).clamp(0.1, 600.0).toDouble(),
              brainDump: brainDump,
            ),
      neighbors: neighbors.take(5).toList(),
      steps: job.steps,
    );
  }

  /// Link inputs plus any link written inside the text, `http(s)` only, unique.
  static List<String> _urls(MemoryCard card, String text) {
    final seen = <String>{};
    for (final r in card.rawInputs) {
      final url = r.sourceUrl;
      if (url != null) seen.add(url);
    }
    for (final u in UrlExtractor.extract(text)) {
      seen.add(u.url);
    }
    return [
      for (final url in seen)
        if (RegExp(r'^https?://', caseSensitive: false).hasMatch(url)) url,
    ].take(_maxUrls).toList();
  }
}
