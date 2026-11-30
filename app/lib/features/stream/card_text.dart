import 'package:material_ui/material_ui.dart' show IconData;
import 'package:vesper_core/vesper_core.dart';

import '../../theme/vesper_icons.dart';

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
  final link = firstLink(card);
  if (link != null) return link.title ?? link.domain;
  if (card.modalities.contains(Modality.url)) return 'A saved link';
  return 'A thought';
}

/// A link the card kept: its address, domain, archived title and favicon.
typedef CardLink = ({String url, String domain, String? title, String? faviconUrl});

/// The domain of [url] without a leading www., or null when it has no host.
String? domainOf(String url) {
  final host = Uri.tryParse(url)?.host.toLowerCase();
  if (host == null || host.isEmpty) return null;
  return host.startsWith('www.') ? host.substring(4) : host;
}

/// The first link of a card: from its archive when digestion has one, else from its raw
/// url inputs, so a link card reads well while it is still being digested.
CardLink? firstLink(MemoryCard card) {
  final archive = card.linkArchives?.firstOrNull;
  if (archive != null) {
    final title = archive.title?.trim();
    return (
      url: archive.url,
      domain: domainOf(archive.url) ?? archive.url,
      title: title == null || title.isEmpty ? null : title,
      faviconUrl: archive.faviconUrl,
    );
  }
  for (final raw in card.rawInputs) {
    final url = raw.sourceUrl;
    if (raw.kind == Modality.url && url != null) {
      return (url: url, domain: domainOf(url) ?? url, title: null, faviconUrl: null);
    }
  }
  return null;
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
  if (summary != null &&
      summary.isNotEmpty &&
      !paragraphs.contains(summary) &&
      !restates(paragraphs, summary)) {
    paragraphs.add(summary);
  }
  final transcript = card.transcriptSegments?.map((s) => s.text.trim()).join(' ').trim();
  if (paragraphs.isEmpty && transcript != null && transcript.isNotEmpty) {
    paragraphs.add(transcript);
  }
  return paragraphs;
}

/// Whether [summary] only says again what the raw [paragraphs] already say: most of its words are
/// in them. The drawer then shows the user's own words once instead of twice.
bool restates(List<String> paragraphs, String summary) {
  if (paragraphs.isEmpty) return false;
  Set<String> words(String s) => {
    for (final w in s.toLowerCase().split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
      if (w.length > 2) w,
  };
  final summaryWords = words(summary);
  if (summaryWords.isEmpty) return false;
  final rawWords = words(paragraphs.join(' '));
  return summaryWords.where(rawWords.contains).length / summaryWords.length >= 0.75;
}

/// True while the card has not been digested yet (it shows the quiet "Divining..." line).
bool isDivining(MemoryCard card) => card.digestion.status == DigestionStatus.divining;

/// A finished card whose crew run left steps undone: it shows the subtle retry icon, and
/// tapping that re-queues only those steps (Requirement 7.4).
bool hasFailedSteps(MemoryCard card) =>
    card.digestion.status == DigestionStatus.indexed && card.digestion.failedSteps.isNotEmpty;

/// Whether the card should offer the retry icon: some steps did not finish, or the whole
/// digestion failed. Its raw content stays fully readable either way (spec 03, 1.5).
bool offersRetry(MemoryCard card) =>
    hasFailedSteps(card) || card.digestion.status == DigestionStatus.failed;

/// The drawer's plain sentence about steps that did not finish, or null.
String? failedStepsSentence(MemoryCard card) {
  if (!offersRetry(card)) return null;
  if (card.digestion.status == DigestionStatus.failed) {
    return 'The digestion did not finish. It can run again.';
  }
  return card.digestion.mode == DigestionMode.local
      ? 'Kept with a quick local read. The full digestion can run again.'
      : 'Part of the digestion did not finish. It can run again.';
}

/// A card made of more than one raw input (text with an image, an image with a voice
/// note...). Shown as one restrained icon on the card and as a sentence in the drawer.
bool isCombo(MemoryCard card) => card.rawInputs.length > 1;

/// The single restrained mark a resting card may carry, or null (never a badge).
IconData? cardMarker(MemoryCard card) {
  if (card.structuredTable != null) return VesperIcons.table;
  if (isCombo(card)) return VesperIcons.combo;
  return null;
}

/// What a combo is made of, as one plain sentence for the drawer:
/// "Kept as text, 2 images and a voice note." Null for a single-input card.
String? comboSentence(MemoryCard card) {
  if (!isCombo(card)) return null;
  final counts = <Modality, int>{};
  for (final raw in card.rawInputs) {
    counts[raw.kind] = (counts[raw.kind] ?? 0) + 1;
  }
  String part(Modality kind, int n) => switch (kind) {
    Modality.text => 'text',
    Modality.image => n == 1 ? 'an image' : '$n images',
    Modality.audio => n == 1 ? 'a voice note' : '$n voice notes',
    Modality.url => n == 1 ? 'a link' : '$n links',
    Modality.file => n == 1 ? 'a file' : '$n files',
  };
  final parts = [for (final e in counts.entries) part(e.key, e.value)];
  final list = parts.length == 1
      ? parts.single
      : '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
  return 'Kept as $list.';
}

/// A Brain Dump child says which part of the recording it is, as one plain sentence
/// ("A part of a Brain Dump, 0:42 to 1:15."). Null for any other card.
String? brainDumpSentence(MemoryCard card) {
  final slice = card.audioSlice;
  if (card.brainDumpParentId == null || slice == null) return null;
  String clock(double sec) {
    final s = sec.floor();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  return 'A part of a Brain Dump, ${clock(slice.startSec)} to ${clock(slice.endSec)}.';
}

/// "A comparison table" row text for the drawer, or null.
String? tableSentence(MemoryCard card) {
  final table = card.structuredTable;
  if (table == null) return null;
  return 'Includes a comparison table.';
}
