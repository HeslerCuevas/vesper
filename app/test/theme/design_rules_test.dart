import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps the approved "midnight archival desk" look from drifting into generic
/// dark-dashboard styling. These rules are in .kiro/steering/design-system.md; a
/// violation here is a design bug, not a style nit.
void main() {
  final dartFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.endsWith('.g.dart') && !f.path.endsWith('.freezed.dart'))
      .toList();

  String rel(File f) => f.path.replaceAll(r'\', '/');

  /// Lines in lib/ matching [pattern], excluding files whose path matches [allow].
  List<String> offenders(RegExp pattern, {RegExp? allow, bool skipComments = true}) {
    final found = <String>[];
    for (final file in dartFiles) {
      final path = rel(file);
      if (allow != null && allow.hasMatch(path)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (skipComments && line.trimLeft().startsWith('//')) continue;
        if (pattern.hasMatch(line)) found.add('$path:${i + 1}: ${line.trim()}');
      }
    }
    return found;
  }

  test('no emojis or pictographic symbols anywhere in app code', () {
    // Emoticons, pictographs, transport, dingbats, misc symbols, arrows-as-icons and
    // the variation selector that turns text glyphs into emoji.
    final emoji = RegExp(
      '[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{2190}-\u{21FF}]',
      unicode: true,
    );
    expect(offenders(emoji, skipComments: false), isEmpty);
  });

  test('no middot chains: metadata is quiet prose, not " · " separated labels', () {
    expect(offenders(RegExp('\u00B7|\u2022'), skipComments: false), isEmpty);
  });

  test('no all-caps eyebrow labels', () {
    expect(offenders(RegExp(r'\.toUpperCase\(|TextCapitalization\.characters')), isEmpty);
  });

  test('no monospace or retired font families', () {
    final fonts = RegExp(
      r'JetBrains|Newsreader|monospace|Courier|Menlo|Consolas|fontFamilyFallback',
      caseSensitive: false,
    );
    expect(offenders(fonts, skipComments: false), isEmpty);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final families = RegExp(
      r'^\s*- family:\s*(.+)$',
      multiLine: true,
    ).allMatches(pubspec).map((m) => m.group(1)!.trim()).toSet();
    expect(families, {'Source Serif 4', 'Inter'});
  });

  test('colors come from the theme: no raw color literals or Material palettes', () {
    final raw = RegExp(r'\bColor\(\s*0x|\bColors\.(?!transparent\b)|\bColor\.from(ARGB|RGBO)\b');
    expect(offenders(raw, allow: RegExp(r'^lib/theme/')), isEmpty);
  });

  test('icons come from VesperIcons: Lucide outline only, never Material or Cupertino', () {
    expect(offenders(RegExp(r'\bIcons\.|CupertinoIcons|MaterialIcons')), isEmpty);
    expect(
      offenders(RegExp(r'lucide_icons'), allow: RegExp(r'^lib/theme/vesper_icons\.dart$')),
      isEmpty,
      reason: 'only vesper_icons.dart may import Lucide, so the 1.5 px weight stays consistent',
    );
    expect(offenders(RegExp(r'LucideIcons(?!300)\b')), isEmpty);
  });

  test('no drop shadows, glows or neon: depth is hairline plus surface step', () {
    expect(offenders(RegExp(r'\bBoxShadow\(|\bShadow\(|\bDropShadow|MaskFilter\.blur')), isEmpty);
    expect(offenders(RegExp(r'\belevation:\s*(?!0\b)\d')), isEmpty);
  });

  test('gradients exist only inside lib/fx (lantern, mist, ember atmosphere)', () {
    final gradient = RegExp(r'\b(Linear|Radial|Sweep)Gradient\b|\bGradient\(');
    expect(offenders(gradient, allow: RegExp(r'^lib/fx/')), isEmpty);
  });

  test('cards use hairline borders only: no colored border or side colors', () {
    final colored = RegExp(
      r'Border(Side)?(\.all)?\(\s*(color:(?!\s*((tokens|VesperTokens|t)\.hairline|VesperColors\.hairline)))',
    );
    expect(offenders(colored, allow: RegExp(r'^lib/theme/')), isEmpty);
  });
}
