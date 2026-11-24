import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper_core/vesper_core.dart';

/// A valid card for widget tests. Times are given in local time on purpose: the
/// quiet timestamp is a local-time string.
MemoryCard makeCard(
  String id, {
  required DateTime createdAt,
  String? headline,
  String? text,
  String? summary,
  bool voice = false,
  bool pinned = false,
  DateTime? lastInteractedAt,
  DateTime? expiresAt,
  ContextStamp? stamp,
}) => MemoryCard(
  id: id,
  createdAt: createdAt.toUtc(),
  lastInteractedAt: (lastInteractedAt ?? createdAt).toUtc(),
  isPinned: pinned,
  expiresAt: expiresAt?.toUtc(),
  rawInputs: [
    if (text != null) RawInput(id: '${id}_raw', kind: Modality.text, order: 0, text: text),
  ],
  modalities: [if (text != null) Modality.text, if (voice) Modality.audio],
  digestion: const Digestion(status: DigestionStatus.indexed),
  headline: headline,
  summary: summary,
  contextStamp:
      stamp ??
      const ContextStamp(dayOfWeek: DayOfWeek.mon, timeOfDay: '20:12', utcOffsetMinutes: 0),
);

Future<void> storeAll(CardRepository repo, Iterable<MemoryCard> cards) async {
  for (final card in cards) {
    await repo.upsert(card);
  }
}
