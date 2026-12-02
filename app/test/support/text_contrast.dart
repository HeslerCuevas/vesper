import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Material;
import 'package:vesper/theme/vesper_colors.dart';

/// A contrast check by the colours the app asked for, not by the pixels it drew.
///
/// Flutter's `textContrastGuideline` samples a screenshot at one pixel per logical pixel. Thin 12
/// to 14 dp text is anti-aliased so softly there that its brightest pixel is half its colour, and a
/// perfectly legible caption reads as 1.6 to 1. This walks every painted [RichText] instead: it
/// takes the colour of each run of text, lays the opacities above it over the nearest opaque
/// background in the widget tree (a [DecoratedBox], a [ColoredBox], a [Material], else the canvas)
/// and measures the WCAG 2.x ratio. It reports every run under [minimum] (3:1 for large text).
///
/// The Mists of Forgetfulness are deliberately inside this check: text alpha there is
/// `max(prominence, roleFloor)` (design-system.md), so a fully misted card is measured at its
/// dimmest.
List<String> lowContrastText(WidgetTester tester, {double minimum = 4.5}) {
  final failures = <String>[];
  for (final element in find.byType(RichText).evaluate()) {
    final widget = element.widget as RichText;
    final plain = widget.text.toPlainText(includeSemanticsLabels: false).trim();
    if (plain.isEmpty) continue;

    var hidden = false;
    var opacity = 1.0;
    Color? background;
    element.visitAncestorElements((ancestor) {
      final w = ancestor.widget;
      if (w is Offstage && w.offstage) hidden = true;
      if (w is Visibility && !w.visible) hidden = true;
      if (w is Opacity) opacity *= w.opacity;
      if (w is FadeTransition) opacity *= w.opacity.value;
      if (background == null) {
        if (w is DecoratedBox) {
          final decoration = w.decoration;
          if (decoration is BoxDecoration && decoration.color != null) {
            background = _over(decoration.color!, VesperColors.canvas);
          }
        } else if (w is ColoredBox) {
          background = _over(w.color, VesperColors.canvas);
        } else if (w is Material && w.color != null && w.color!.a > 0) {
          background = _over(w.color!, VesperColors.canvas);
        }
      }
      return !hidden;
    });
    if (hidden || opacity <= 0.01) continue;
    final bg = background ?? VesperColors.canvas;

    void visit(InlineSpan span, TextStyle? inherited) {
      if (span is! TextSpan) return;
      final style = inherited?.merge(span.style) ?? span.style;
      final text = span.text?.trim() ?? '';
      if (text.isNotEmpty) {
        final color = style?.color;
        if (color != null) {
          final fg = _over(color.withValues(alpha: color.a * opacity), bg);
          final size = style?.fontSize ?? 14;
          final bold = (style?.fontWeight?.value ?? 400) >= 700;
          final large = size >= 24 || (size >= 18.66 && bold);
          // An icon is a glyph from a private-use code point: a graphic, held to 3:1 (WCAG 1.4.11).
          final icon = text.runes.every((r) => r >= 0xE000 && r <= 0xF8FF);
          final need = large || icon ? 3.0 : minimum;
          final ratio = contrastRatio(fg, bg);
          if (ratio < need) {
            failures.add(
              '"${text.length > 40 ? '${text.substring(0, 40)}...' : text}" at '
              '${size.toStringAsFixed(0)} dp is ${ratio.toStringAsFixed(2)}:1, needs $need:1',
            );
          }
        }
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }

    visit(widget.text, null);
  }
  return failures;
}

/// WCAG 2.x contrast ratio of two opaque colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// [top] laid over the opaque [below].
Color _over(Color top, Color below) => Color.alphaBlend(top, below);
