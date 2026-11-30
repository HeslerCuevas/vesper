import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/digest_providers.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../stream/card_text.dart';
import '../stream/structured_table_view.dart';
import 'inspection_widgets.dart';

/// How a memory was understood: the digested summary, a picture's description and palette,
/// the text read from a picture (OCR), a comparison table and the tags. Everything here is
/// derived, so none of it ever replaces the original (GR-04). The tags can be edited in
/// place; an edit marks them `userEdited`, which re-digestion keeps (spec 03, 2.3).
class DerivedSection extends ConsumerWidget {
  const DerivedSection({
    required this.card,
    required this.editing,
    required this.tags,
    required this.onTagsChanged,
    super.key,
  });

  final MemoryCard card;

  /// Tags show as removable items with an "Add a tag" field.
  final bool editing;

  /// The tags as they stand now (the edit in progress, or the card's own).
  final List<String> tags;
  final ValueChanged<List<String>> onTagsChanged;

  /// The summary when it adds something to what the user wrote.
  static String? distinctSummary(MemoryCard card) {
    final summary = card.summary?.trim();
    if (summary == null || summary.isEmpty) return null;
    final raw = [
      for (final r in card.rawInputs)
        if (r.text?.trim().isNotEmpty ?? false) r.text!.trim(),
    ];
    if (raw.contains(summary) || restates(raw, summary)) return null;
    return summary;
  }

  /// Whether there is anything to show besides the tags editor.
  static bool hasContent(MemoryCard card) =>
      distinctSummary(card) != null ||
      (card.visualDescription?.trim().isNotEmpty ?? false) ||
      (card.visualMetadata?.hexPalette.isNotEmpty ?? false) ||
      (card.ocrText?.trim().isNotEmpty ?? false) ||
      card.structuredTable != null ||
      card.topicTags.isNotEmpty ||
      offersRetry(card);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final summary = distinctSummary(card);
    final description = card.visualDescription?.trim();
    final palette = card.visualMetadata;
    final ocr = card.ocrText?.trim();
    final table = card.structuredTable;
    final children = <Widget>[];

    void gap() => children.add(const SizedBox(height: VesperMetrics.s4));

    if (offersRetry(card)) {
      children
        ..add(Text(failedStepsSentence(card)!, style: type.caption))
        ..add(const SizedBox(height: VesperMetrics.s2))
        ..add(
          Align(
            alignment: Alignment.centerLeft,
            child: QuietButton(
              label: 'Try again',
              icon: VesperIcons.retry,
              onPressed: () => ref.read(outboxWorkerProvider).retryFailed(card.id),
            ),
          ),
        );
      gap();
    }
    if (summary != null) {
      children.add(Text(summary, style: type.bodyLarge));
      gap();
    }
    if (description != null && description.isNotEmpty) {
      children.add(Text(description, style: type.body));
      gap();
    }
    if (palette != null && palette.hexPalette.isNotEmpty) {
      children.add(PaletteSwatches(hexes: palette.hexPalette, names: palette.dominantColors));
      gap();
    }
    if (ocr != null && ocr.isNotEmpty) {
      children
        ..add(const InspectionHeading('Text found in the picture'))
        ..add(Text(ocr, style: type.bodyLarge.copyWith(fontSize: 15)));
      gap();
    }
    if (table != null) {
      children
        ..add(const InspectionHeading('Comparison table'))
        ..add(StructuredTableView(table: table));
      gap();
    }
    if (editing || tags.isNotEmpty) {
      children
        ..add(const InspectionHeading('Tags'))
        ..add(TagEditor(tags: tags, editing: editing, onChanged: onTagsChanged));
      gap();
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

/// Tags as quiet outlined labels. While editing, each can be removed and a new one typed
/// in. A memory keeps at most [maxTags], each 1 to [maxLength] characters, no repeats.
class TagEditor extends StatefulWidget {
  const TagEditor({required this.tags, required this.editing, required this.onChanged, super.key});

  static const maxTags = 8;
  static const maxLength = 40;

  final List<String> tags;
  final bool editing;
  final ValueChanged<List<String>> onChanged;

  /// [tags] with [raw] added when it is a usable new tag; otherwise unchanged.
  static List<String> withTag(List<String> tags, String raw) {
    final tag = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (tag.isEmpty || tag.length > maxLength || tags.length >= maxTags) return tags;
    if (tags.any((t) => t.toLowerCase() == tag.toLowerCase())) return tags;
    return [...tags, tag];
  }

  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _add() {
    widget.onChanged(TagEditor.withTag(widget.tags, _field.text));
    _field.clear();
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: VesperMetrics.s2,
          runSpacing: VesperMetrics.s2,
          children: [
            for (final tag in widget.tags)
              Container(
                padding: EdgeInsets.fromLTRB(
                  VesperMetrics.s3,
                  VesperMetrics.s1,
                  widget.editing ? VesperMetrics.s1 : VesperMetrics.s3,
                  VesperMetrics.s1,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
                  border: Border.all(color: VesperColors.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tag, style: type.body.copyWith(fontSize: 13)),
                    if (widget.editing)
                      Semantics(
                        button: true,
                        label: 'Remove tag $tag',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onChanged([
                            for (final t in widget.tags)
                              if (t != tag) t,
                          ]),
                          child: const Padding(
                            padding: EdgeInsets.all(VesperMetrics.s1),
                            child: Icon(VesperIcons.close, size: VesperMetrics.iconSmall),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        if (widget.editing && widget.tags.length < TagEditor.maxTags) ...[
          const SizedBox(height: VesperMetrics.s2),
          SizedBox(
            height: VesperMetrics.inputHeight,
            child: TextField(
              controller: _field,
              style: type.body.copyWith(color: VesperColors.textPrimary),
              cursorColor: VesperColors.accent,
              maxLength: TagEditor.maxLength,
              buildCounter: (context, {required currentLength, required isFocused, maxLength}) =>
                  null,
              decoration: const InputDecoration(hintText: 'Add a tag'),
              onSubmitted: (_) => _add(),
            ),
          ),
        ],
      ],
    );
  }
}
