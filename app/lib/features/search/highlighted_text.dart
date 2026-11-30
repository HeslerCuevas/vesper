import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../theme/vesper_colors.dart';

/// The soft terracotta underline of a search match (spec 04, Requirement 5.1): a 1.5 dp line
/// under the matched words, nothing around them and no glow.
class SearchMatchStyle {
  const SearchMatchStyle._();

  static const double thickness = 1.5;

  /// Terracotta at 80%: soft against the stone text, and a line is decoration, not text, so
  /// the text contrast rules are unaffected.
  static Color get underline => VesperColors.accent.withValues(alpha: 0.8);

  static TextStyle apply(TextStyle base) => base.copyWith(
    decoration: TextDecoration.underline,
    decorationColor: underline,
    decorationThickness: thickness,
    decorationStyle: TextDecorationStyle.solid,
  );
}

/// [text] with [spans] underlined. Spans outside the text are ignored.
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.text, {
    required this.spans,
    required this.style,
    this.maxLines,
    this.overflow = TextOverflow.ellipsis,
    super.key,
  });

  final String text;
  final List<CharSpan> spans;
  final TextStyle style;
  final int? maxLines;
  final TextOverflow overflow;

  /// The pieces of [text] around [spans], for building rich text and for tests.
  static List<({String text, bool matched})> pieces(String text, List<CharSpan> spans) {
    final out = <({String text, bool matched})>[];
    var at = 0;
    for (final s in spans) {
      final start = s.start.clamp(0, text.length);
      final end = s.end.clamp(0, text.length);
      if (end <= start || start < at) continue;
      if (start > at) out.add((text: text.substring(at, start), matched: false));
      out.add((text: text.substring(start, end), matched: true));
      at = end;
    }
    if (at < text.length) out.add((text: text.substring(at), matched: false));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    if (spans.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }
    final matchStyle = SearchMatchStyle.apply(style);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final p in pieces(text, spans))
            TextSpan(text: p.text, style: p.matched ? matchStyle : null),
        ],
      ),
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
