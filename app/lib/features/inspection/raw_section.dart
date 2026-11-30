import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../stream/card_bodies.dart';
import '../stream/card_text.dart';
import 'inspection_widgets.dart';
import 'original_saver.dart';
import 'safe_markdown.dart';
import 'url_opener.dart';

/// What the user kept, exactly as they kept it (GR-04): the full text, each picture at full
/// resolution, each file, and each saved link with its archived summary. Every stored
/// original can be downloaded unchanged.
///
/// A voice note's player and transcript are placed by the caller, because they are shared
/// with the Brain Dump segments (spec 03, task 3).
class RawSection extends ConsumerWidget {
  const RawSection({required this.card, this.voice, super.key});

  final MemoryCard card;

  /// The voice player and transcript, drawn where the recording sits among the inputs.
  final Widget? voice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final archives = {for (final a in card.linkArchives ?? const <LinkArchive>[]) a.url: a};
    final shownUrls = <String>{};
    final children = <Widget>[];
    var voiceDrawn = false;

    void gap() => children.add(const SizedBox(height: VesperMetrics.s4));

    for (final input in card.rawInputs) {
      switch (input.kind) {
        case Modality.text:
          final text = input.text?.trim();
          if (text != null && text.isNotEmpty) {
            children.add(Text(text, style: type.bodyLarge));
            gap();
          }
        case Modality.image:
          final media = input.mediaId;
          if (media != null) {
            children
              ..add(ZoomableImage(mediaId: media))
              ..add(const SizedBox(height: VesperMetrics.s2))
              ..add(DownloadOriginalButton(input: input));
            gap();
          }
        case Modality.audio:
          if (!voiceDrawn && voice != null) {
            children.add(voice!);
            voiceDrawn = true;
          }
          if (input.mediaId != null) {
            children
              ..add(const SizedBox(height: VesperMetrics.s2))
              ..add(DownloadOriginalButton(input: input));
          }
          gap();
        case Modality.file:
          if (input.mediaId != null) {
            children.add(FileOriginal(input: input));
            gap();
          }
        case Modality.url:
          final url = input.sourceUrl;
          if (url != null && shownUrls.add(url)) {
            children.add(LinkOriginal(url: url, archive: archives[url]));
            gap();
          }
      }
    }
    // Archives whose address is not among the raw inputs (a link found in the text).
    for (final archive in archives.values) {
      if (shownUrls.add(archive.url)) {
        children
          ..add(LinkOriginal(url: archive.url, archive: archive))
          ..add(const SizedBox(height: VesperMetrics.s4));
      }
    }
    // A recording with no stored text still shows its transcript, so the words are never
    // missing from the original.
    if (children.isEmpty) {
      for (final paragraph in cardBody(card)) {
        children
          ..add(Text(paragraph, style: type.bodyLarge))
          ..add(const SizedBox(height: VesperMetrics.s3));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

/// A saved link: its archived title and summary, the snapshot as safe Markdown, and
/// "Open original". The snapshot survives link rot (REQ-DIG-03).
class LinkOriginal extends ConsumerWidget {
  const LinkOriginal({required this.url, this.archive, super.key});

  final String url;
  final LinkArchive? archive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final domain = domainOf(url) ?? url;
    final title = archive?.title?.trim();
    final snapshot = archive?.snapshotText?.trim();
    final bullets = archive?.bullets ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            LinkFavicon(url: archive?.faviconUrl, color: VesperColors.textSecondary),
            const SizedBox(width: VesperMetrics.s2),
            Flexible(child: Text(domain, style: type.caption)),
          ],
        ),
        if (title != null && title.isNotEmpty) ...[
          const SizedBox(height: VesperMetrics.s2),
          Text(title, style: type.label.copyWith(fontSize: 16, color: VesperColors.textPrimary)),
        ],
        if (bullets.isNotEmpty) ...[
          const SizedBox(height: VesperMetrics.s2),
          for (final bullet in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: VesperMetrics.s1),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 20, child: Text('-', style: type.bodyLarge)),
                  Expanded(child: Text(bullet, style: type.bodyLarge.copyWith(fontSize: 15))),
                ],
              ),
            ),
        ],
        if (snapshot != null && snapshot.isNotEmpty) ...[
          const SizedBox(height: VesperMetrics.s3),
          SafeMarkdown(
            source: snapshot,
            onOpenLink: (link) => ref.read(urlOpenerProvider).open(link),
          ),
        ],
        const SizedBox(height: VesperMetrics.s2),
        OpenOriginalButton(url: url),
      ],
    );
  }
}

/// A PDF or other file kept as an original, with its name and a download.
class FileOriginal extends StatelessWidget {
  const FileOriginal({required this.input, super.key});

  final RawInput input;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(VesperIcons.file, size: VesperMetrics.iconSmall),
            const SizedBox(width: VesperMetrics.s2),
            Flexible(child: Text(originalFileName(input), style: type.bodyLarge)),
          ],
        ),
        const SizedBox(height: VesperMetrics.s2),
        DownloadOriginalButton(input: input),
      ],
    );
  }
}

/// "Open original": the page in a new tab, or its address on the clipboard where the
/// platform cannot open a browser from here.
class OpenOriginalButton extends ConsumerStatefulWidget {
  const OpenOriginalButton({required this.url, super.key});

  final String url;

  @override
  ConsumerState<OpenOriginalButton> createState() => _OpenOriginalButtonState();
}

class _OpenOriginalButtonState extends ConsumerState<OpenOriginalButton> {
  String? _note;

  Future<void> _open() async {
    final result = await ref.read(urlOpenerProvider).open(widget.url);
    if (!mounted) return;
    setState(() {
      _note = switch (result) {
        UrlOpenResult.opened => null,
        UrlOpenResult.copied => 'The link is copied. Paste it into a browser.',
        UrlOpenResult.refused => 'Only web links can be opened.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QuietButton(label: 'Open original', icon: VesperIcons.openOriginal, onPressed: _open),
        if (_note != null) ...[
          const SizedBox(height: VesperMetrics.s2),
          Text(_note!, style: type.caption),
        ],
      ],
    );
  }
}

/// "Download original": the stored bytes, unchanged, under the name they came with.
class DownloadOriginalButton extends ConsumerStatefulWidget {
  const DownloadOriginalButton({required this.input, super.key});

  final RawInput input;

  @override
  ConsumerState<DownloadOriginalButton> createState() => _DownloadOriginalButtonState();
}

class _DownloadOriginalButtonState extends ConsumerState<DownloadOriginalButton> {
  String? _note;

  Future<void> _download() async {
    final mediaId = widget.input.mediaId;
    if (mediaId == null) return;
    String? note;
    try {
      final bytes = await ref.read(mediaStoreProvider).read(mediaId);
      final saved = await ref
          .read(originalSaverProvider)
          .save(
            fileName: originalFileName(widget.input),
            bytes: bytes,
            mime: widget.input.mime ?? 'application/octet-stream',
          );
      note = saved ? 'Saved.' : null;
    } on Object {
      note = 'The original could not be saved.';
    }
    if (mounted) setState(() => _note = note);
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QuietButton(label: 'Download original', icon: VesperIcons.download, onPressed: _download),
        if (_note != null) ...[
          const SizedBox(height: VesperMetrics.s2),
          Text(_note!, style: type.caption),
        ],
      ],
    );
  }
}
