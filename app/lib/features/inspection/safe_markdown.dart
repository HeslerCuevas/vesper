import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'url_opener.dart';

/// A run of text with one style (and maybe one link).
@immutable
class MdSpan {
  const MdSpan(this.text, {this.bold = false, this.italic = false, this.link});

  final String text;
  final bool bold;
  final bool italic;

  /// A safe `http(s)` address, or null.
  final String? link;

  @override
  bool operator ==(Object other) =>
      other is MdSpan &&
      other.text == text &&
      other.bold == bold &&
      other.italic == italic &&
      other.link == link;

  @override
  int get hashCode => Object.hash(text, bold, italic, link);

  @override
  String toString() =>
      'MdSpan($text${bold ? ', bold' : ''}${italic ? ', italic' : ''}'
      '${link == null ? '' : ', $link'})';
}

sealed class MdBlock {
  const MdBlock(this.spans);

  final List<MdSpan> spans;
}

class MdHeading extends MdBlock {
  const MdHeading(this.level, super.spans);

  /// 1 to 3.
  final int level;
}

class MdParagraph extends MdBlock {
  const MdParagraph(super.spans);
}

class MdListItem extends MdBlock {
  const MdListItem(this.marker, super.spans);

  /// `-` for a bullet, `1.` for a numbered item.
  final String marker;
}

/// Parses the small Markdown subset an archived page snapshot may use: headings, bullet
/// and numbered lists, `**bold**`, `*italic*` and `[links](https://...)`.
///
/// Everything else is shown as plain text. Raw HTML is text, an image becomes its alt
/// text, and a link survives only when its address is `http` or `https`, so a snapshot can
/// never smuggle in a script address or a tracking pixel (spec 03, 2.2).
List<MdBlock> parseSafeMarkdown(String source) {
  final blocks = <MdBlock>[];
  final paragraph = <String>[];

  void flush() {
    if (paragraph.isEmpty) return;
    blocks.add(MdParagraph(_inline(paragraph.join(' '))));
    paragraph.clear();
  }

  final heading = RegExp(r'^(#{1,6})\s+(.*)$');
  final bullet = RegExp(r'^\s*[-*+]\s+(.*)$');
  final numbered = RegExp(r'^\s*(\d{1,3})[.)]\s+(.*)$');

  for (final raw in source.replaceAll('\r\n', '\n').split('\n')) {
    final line = raw.trimRight();
    if (line.trim().isEmpty) {
      flush();
      continue;
    }
    final h = heading.firstMatch(line.trimLeft());
    if (h != null) {
      flush();
      blocks.add(MdHeading(h.group(1)!.length.clamp(1, 3), _inline(h.group(2)!.trim())));
      continue;
    }
    final b = bullet.firstMatch(line);
    if (b != null) {
      flush();
      blocks.add(MdListItem('-', _inline(b.group(1)!.trim())));
      continue;
    }
    final n = numbered.firstMatch(line);
    if (n != null) {
      flush();
      blocks.add(MdListItem('${n.group(1)}.', _inline(n.group(2)!.trim())));
      continue;
    }
    paragraph.add(line.trim());
  }
  flush();
  return blocks;
}

List<MdSpan> _inline(String text) {
  final spans = <MdSpan>[];
  final buffer = StringBuffer();
  var bold = false;
  var italic = false;

  void emit({String? link}) {
    if (buffer.isEmpty) return;
    spans.add(MdSpan(buffer.toString(), bold: bold, italic: italic, link: link));
    buffer.clear();
  }

  var i = 0;
  while (i < text.length) {
    final c = text[i];
    if (c == '!' && i + 1 < text.length && text[i + 1] == '[') {
      // An image is only its alt text: nothing is ever fetched from a snapshot.
      final link = _link(text, i + 1);
      if (link != null) {
        buffer.write(link.label);
        i = link.end;
        continue;
      }
    }
    if (c == '[') {
      final link = _link(text, i);
      if (link != null) {
        emit();
        buffer.write(link.label);
        emit(link: isSafeWebUrl(link.url) ? link.url.trim() : null);
        i = link.end;
        continue;
      }
    }
    if (c == '*' && i + 1 < text.length && text[i + 1] == '*') {
      emit();
      bold = !bold;
      i += 2;
      continue;
    }
    if (c == '*') {
      emit();
      italic = !italic;
      i += 1;
      continue;
    }
    buffer.write(c);
    i += 1;
  }
  emit();
  return spans;
}

({String label, String url, int end})? _link(String text, int open) {
  final close = text.indexOf(']', open + 1);
  if (close == -1 || close + 1 >= text.length || text[close + 1] != '(') return null;
  final end = text.indexOf(')', close + 2);
  if (end == -1) return null;
  return (
    label: text.substring(open + 1, close),
    url: text.substring(close + 2, end),
    end: end + 1,
  );
}

/// Renders [source] with [parseSafeMarkdown]. Links open through [onOpenLink].
class SafeMarkdown extends StatefulWidget {
  const SafeMarkdown({required this.source, required this.onOpenLink, super.key});

  final String source;
  final void Function(String url) onOpenLink;

  @override
  State<SafeMarkdown> createState() => _SafeMarkdownState();
}

class _SafeMarkdownState extends State<SafeMarkdown> {
  final _recognizers = <TapGestureRecognizer>[];

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  InlineSpan _span(MdSpan span, TextStyle base) {
    var style = base;
    if (span.bold) style = style.copyWith(fontWeight: FontWeight.w600);
    if (span.italic) style = style.copyWith(fontStyle: FontStyle.italic);
    final link = span.link;
    if (link == null) return TextSpan(text: span.text, style: style);
    final tap = TapGestureRecognizer()..onTap = () => widget.onOpenLink(link);
    _recognizers.add(tap);
    return TextSpan(
      text: span.text,
      recognizer: tap,
      style: style.copyWith(
        color: VesperColors.accentText,
        decoration: TextDecoration.underline,
        decorationColor: VesperColors.accentText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final type = VesperTypography.of(context);
    final blocks = parseSafeMarkdown(widget.source);
    final body = type.bodyLarge.copyWith(fontSize: 15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks)
          Padding(
            padding: const EdgeInsets.only(bottom: VesperMetrics.s3),
            child: switch (block) {
              MdHeading() => Text.rich(
                TextSpan(
                  children: [
                    for (final s in block.spans)
                      _span(
                        s,
                        body.copyWith(
                          fontSize: block.level == 1 ? 18 : 16,
                          fontWeight: FontWeight.w600,
                          color: VesperColors.textPrimary,
                        ),
                      ),
                  ],
                ),
              ),
              MdListItem() => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(block.marker, style: body.copyWith(color: VesperColors.mist)),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [for (final s in block.spans) _span(s, body)]),
                    ),
                  ),
                ],
              ),
              MdParagraph() => Text.rich(
                TextSpan(children: [for (final s in block.spans) _span(s, body)]),
              ),
            },
          ),
      ],
    );
  }
}
