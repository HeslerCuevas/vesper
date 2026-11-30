import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show IconData;
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import 'card_text.dart';

/// The first rows of a comparison table, as an Index Card shows them (spec 03, 1.1).
@immutable
class TablePreview {
  const TablePreview({required this.headers, required this.rows, required this.hiddenRows});

  /// At most [maxRows] rows of at most [maxColumns] columns.
  static const maxRows = 3;
  static const maxColumns = 3;

  factory TablePreview.of(StructuredTable table) {
    List<String> cut(List<String> cells) => cells.take(maxColumns).toList(growable: false);
    return TablePreview(
      headers: cut(table.headers),
      rows: [for (final row in table.rows.take(maxRows)) cut(row)],
      hiddenRows: table.rows.length > maxRows ? table.rows.length - maxRows : 0,
    );
  }

  final List<String> headers;
  final List<List<String>> rows;

  /// Rows beyond the preview. The drawer shows the whole table.
  final int hiddenRows;

  @override
  bool operator ==(Object other) =>
      other is TablePreview &&
      listEquals(other.headers, headers) &&
      other.hiddenRows == hiddenRows &&
      other.rows.length == rows.length &&
      [for (var i = 0; i < rows.length; i++) listEquals(rows[i], other.rows[i])].every((e) => e);

  @override
  int get hashCode => Object.hash(Object.hashAll(headers), hiddenRows, rows.length);
}

/// The voice clip a card plays: its media, length and, for a Brain Dump child, its slice.
@immutable
class VoicePreview {
  const VoicePreview({this.mediaId, this.durationSec, this.slice});

  /// Null while the recording has no stored original (nothing to play).
  final String? mediaId;
  final double? durationSec;
  final AudioSlice? slice;

  bool get playable => mediaId != null;

  /// How long the clip plays, from the slice when there is one.
  double? get lengthSec => slice == null ? durationSec : slice!.endSec - slice!.startSec;

  @override
  bool operator ==(Object other) =>
      other is VoicePreview &&
      other.mediaId == mediaId &&
      other.durationSec == durationSec &&
      other.slice == slice;

  @override
  int get hashCode => Object.hash(mediaId, durationSec, slice);
}

/// Everything an Index Card draws, derived from one [MemoryCard] and nothing else.
///
/// Equality is by value, so a card watching its own view model through `select`
/// rebuilds only when something it shows changes (spec 03, task 1.1).
@immutable
class CardViewModel {
  const CardViewModel({
    required this.id,
    required this.title,
    required this.excerpt,
    required this.createdAt,
    required this.lastInteractedAt,
    required this.isPinned,
    required this.divining,
    required this.canRetry,
    this.expiresAt,
    this.marker,
    this.table,
    this.imageMediaId,
    this.link,
    this.voice,
  });

  factory CardViewModel.of(MemoryCard card) {
    final table = card.structuredTable;
    final voiceInput = card.rawInputs
        .where((r) => r.kind == Modality.audio)
        .firstWhere((r) => r.mediaId != null, orElse: () => _noAudio);
    return CardViewModel(
      id: card.id,
      title: cardTitle(card),
      excerpt: cardExcerpt(card),
      createdAt: card.createdAt,
      lastInteractedAt: card.lastInteractedAt,
      isPinned: card.isPinned,
      divining: isDivining(card),
      canRetry: offersRetry(card),
      expiresAt: card.expiresAt,
      marker: cardMarker(card),
      table: table == null || table.headers.isEmpty ? null : TablePreview.of(table),
      imageMediaId: card.rawInputs
          .where((r) => r.kind == Modality.image && r.mediaId != null)
          .map((r) => r.mediaId)
          .firstOrNull,
      link: firstLink(card),
      voice: isVoiceCard(card)
          ? VoicePreview(
              mediaId: voiceInput.mediaId,
              durationSec: voiceInput.durationSec,
              slice: card.audioSlice,
            )
          : null,
    );
  }

  static const _noAudio = RawInput(id: '', kind: Modality.audio, order: 0);

  final String id;

  /// The serif headline, or the raw first line while the card is being divined.
  final String title;

  /// The preview text: the summary, else the raw text.
  final String excerpt;
  final DateTime createdAt;
  final DateTime lastInteractedAt;
  final bool isPinned;

  /// The crew has not answered yet: the card shows the quiet "Divining..." line.
  final bool divining;

  /// Some steps (or the whole digestion) failed: the card shows the subtle retry icon.
  final bool canRetry;

  /// When the card dissolves, or null for a permanent one (GR-03).
  final DateTime? expiresAt;

  /// The one restrained mark a table or combo card may carry. Never a badge.
  final IconData? marker;
  final TablePreview? table;
  final String? imageMediaId;
  final CardLink? link;
  final VoicePreview? voice;

  /// Decay prominence at [now] (1 while fresh or pinned).
  double prominenceAt(DateTime now) =>
      Decay.prominence(lastInteractedAt: lastInteractedAt, isPinned: isPinned, now: now);

  @override
  bool operator ==(Object other) =>
      other is CardViewModel &&
      other.id == id &&
      other.title == title &&
      other.excerpt == excerpt &&
      other.createdAt == createdAt &&
      other.lastInteractedAt == lastInteractedAt &&
      other.isPinned == isPinned &&
      other.divining == divining &&
      other.canRetry == canRetry &&
      other.expiresAt == expiresAt &&
      other.marker == marker &&
      other.table == table &&
      other.imageMediaId == imageMediaId &&
      other.link == link &&
      other.voice == voice;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    excerpt,
    createdAt,
    lastInteractedAt,
    isPinned,
    divining,
    canRetry,
    expiresAt,
    marker,
    table,
    imageMediaId,
    link,
    voice,
  );
}

/// Every card by id. A card watches `cardByIdProvider(id)` (a `select` on this map), so
/// one changed card does not rebuild the others.
final cardIndexProvider = Provider<Map<String, MemoryCard>>((ref) {
  final cards = ref.watch(allCardsProvider).value ?? const <MemoryCard>[];
  return {for (final card in cards) card.id: card};
});

/// One card, re-emitted only when that card changes.
final cardByIdProvider = Provider.family<MemoryCard?, String>(
  (ref, id) => ref.watch(cardIndexProvider.select((index) => index[id])),
);

/// What card [id] draws, re-emitted only when something it shows changes.
final cardViewModelProvider = Provider.family<CardViewModel?, String>((ref, id) {
  final card = ref.watch(cardByIdProvider(id));
  return card == null ? null : CardViewModel.of(card);
});
