import 'dart:math' as math;

import '../scribe/char_span.dart';
import 'color_lexicon.dart';
import 'lab.dart';

/// A color a query asked for, such as "dark purple" (spec 04, Requirement 4.1).
class ColorTarget {
  const ColorTarget({required this.label, required this.lab});

  /// What the user wrote, normalized: `dark purple`.
  final String label;
  final Lab lab;

  @override
  bool operator ==(Object other) =>
      other is ColorTarget && other.label == label && other.lab == lab;

  @override
  int get hashCode => Object.hash(label, lab);

  @override
  String toString() => 'ColorTarget($label)';
}

/// A color phrase found in a query.
class ColorMatch {
  const ColorMatch(this.span, this.target);

  final CharSpan span;
  final ColorTarget target;
}

/// Finds color words and their modifiers in a lower-case query.
abstract final class ColorQuery {
  /// Modifiers that shift a lexicon color in Lab space.
  static const modifiers = <String>{
    'dark',
    'light',
    'deep',
    'pale',
    'neon',
    'bright',
    'pastel',
    'vivid',
    'muted',
    'dull',
  };

  /// Names that are far more often another word ("snow", "peru", "tan").
  static const _ambiguous = {'snow', 'peru', 'tan'};

  static final Map<String, ColorName> _byName = {
    for (final c in colorLexicon)
      if (!_ambiguous.contains(c.name)) c.name: c,
  };

  static final _word = RegExp('[a-z]+');

  /// The lexicon entry named exactly [name] (after reading "grey" as "gray").
  static ColorName? named(String name) => _byName[name.toLowerCase().replaceAll('grey', 'gray')];

  /// The Lab target for [name] with an optional [modifier].
  static ColorTarget? target(String name, {String? modifier}) {
    final entry = named(name);
    if (entry == null) return null;
    final base = Lab.fromRgb((entry.rgb >> 16) & 0xFF, (entry.rgb >> 8) & 0xFF, entry.rgb & 0xFF);
    return ColorTarget(
      label: modifier == null ? entry.name : '$modifier ${entry.name}',
      lab: modifier == null ? base : applyModifier(base, modifier),
    );
  }

  /// Shifts [lab] by a modifier word: lightness and chroma move, hue stays.
  static Lab applyModifier(Lab lab, String modifier) {
    double lighten(double l, double by) => l + (100 - l) * by;
    final chroma = math.sqrt(lab.a * lab.a + lab.b * lab.b);
    double l = lab.l;
    double scale = 1;
    switch (modifier) {
      case 'dark':
        l = lab.l * 0.6;
      case 'deep':
        l = lab.l * 0.8;
        scale = 1.15;
      case 'light':
        l = lighten(lab.l, 0.45);
        scale = 0.8;
      case 'pale':
        l = lighten(lab.l, 0.6);
        scale = 0.45;
      case 'pastel':
        l = lighten(lab.l, 0.6);
        scale = 0.4;
      case 'neon' || 'bright' || 'vivid':
        l = lighten(lab.l, 0.1);
        scale = 1.35;
      case 'muted' || 'dull':
        scale = 0.5;
    }
    if (chroma == 0) return Lab(l.clamp(0, 100).toDouble(), 0, 0);
    return Lab(l.clamp(0, 100).toDouble(), lab.a * scale, lab.b * scale);
  }

  /// Every color phrase in [lower], longest lexicon name first, with an adjacent modifier
  /// folded into the span. Spans are in [lower]'s own offsets.
  static List<ColorMatch> findAll(String lower) {
    // "grey" and "gray" have the same length, so spans stay valid.
    final text = lower.replaceAll('grey', 'gray');
    final tokens = _word.allMatches(text).toList();
    final out = <ColorMatch>[];
    var i = 0;
    while (i < tokens.length) {
      var matched = 0;
      ColorName? entry;
      for (var n = math.min(3, tokens.length - i); n >= 1; n--) {
        if (!_adjacent(text, tokens, i, n)) continue;
        final name = text.substring(tokens[i].start, tokens[i + n - 1].end).replaceAll('-', ' ');
        final hit = _byName[name];
        if (hit != null) {
          entry = hit;
          matched = n;
          break;
        }
      }
      if (entry == null) {
        i++;
        continue;
      }
      var start = tokens[i].start;
      String? modifier;
      if (i > 0 && _adjacent(text, tokens, i - 1, 2)) {
        final previous = tokens[i - 1].group(0)!;
        // An entry such as "dark blue" already carries its own lightness.
        if (modifiers.contains(previous) && !entry.name.startsWith('$previous ')) {
          modifier = previous;
          start = tokens[i - 1].start;
        }
      }
      final end = tokens[i + matched - 1].end;
      final base = target(entry.name, modifier: modifier)!;
      out.add(ColorMatch(CharSpan(start, end), base));
      i += matched;
    }
    return out;
  }

  /// True when tokens `[from, from + count)` are separated only by one space or hyphen.
  static bool _adjacent(String text, List<RegExpMatch> tokens, int from, int count) {
    for (var k = from; k < from + count - 1; k++) {
      final gap = text.substring(tokens[k].end, tokens[k + 1].start);
      if (gap != ' ' && gap != '-') return false;
    }
    return true;
  }
}
