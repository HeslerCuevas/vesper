import 'package:vesper_core/vesper_core.dart';

/// Plain-language title and excerpt of a card, with sensible fallbacks while the
/// card is still being digested (the headline arrives later, GR-01/GR-02).

String? _firstText(MemoryCard card) {
  for (final raw in card.rawInputs) {
    final text = raw.text?.trim();
    if (text != null && text.isNotEmpty) return text;
  }
  return null;
}

bool isVoiceCard(MemoryCard card) => card.modalities.contains(Modality.audio);

/// The serif title: the digested headline, else the first words of the text, else a
/// name for the kind of memory.
String cardTitle(MemoryCard card) {
  final headline = card.headline?.trim();
  if (headline != null && headline.isNotEmpty) return headline;
  final text = _firstText(card);
  if (text != null) {
    final firstLine = text.split(RegExp(r'[\r\n]')).first.trim();
    final words = firstLine.split(RegExp(r'\s+'));
    return words.length <= 7 ? firstLine : '${words.take(7).join(' ')}…';
  }
  if (isVoiceCard(card)) return 'Voice note';
  if (card.modalities.contains(Modality.image)) return 'A picture';
  if (card.modalities.contains(Modality.url)) return 'A saved link';
  return 'A thought';
}

/// The two or three line excerpt: the summary, else the raw text.
String cardExcerpt(MemoryCard card) {
  final summary = card.summary?.trim();
  if (summary != null && summary.isNotEmpty) return summary;
  final text = _firstText(card);
  if (text != null) return text;
  final transcript = card.transcriptSegments?.map((s) => s.text.trim()).join(' ').trim();
  if (transcript != null && transcript.isNotEmpty) return transcript;
  return '';
}

/// The full text shown in the detail drawer: raw text first, then the digested
/// summary when it adds something.
List<String> cardBody(MemoryCard card) {
  final paragraphs = <String>[];
  for (final raw in card.rawInputs) {
    final text = raw.text?.trim();
    if (text != null && text.isNotEmpty) paragraphs.add(text);
  }
  final summary = card.summary?.trim();
  if (summary != null && summary.isNotEmpty && !paragraphs.contains(summary)) {
    paragraphs.add(summary);
  }
  final transcript = card.transcriptSegments?.map((s) => s.text.trim()).join(' ').trim();
  if (paragraphs.isEmpty && transcript != null && transcript.isNotEmpty) {
    paragraphs.add(transcript);
  }
  return paragraphs;
}
