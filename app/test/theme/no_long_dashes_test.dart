import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Copy never uses an em dash (U+2014) or an en dash (U+2013). Commas, periods and colons
/// read warmer and keep the voice consistent. This scans the Dart source of the app and of
/// vesper_core, written as a character or as an escape, plus the bundled Guest Vault.
void main() {
  // Built from code points so this file never contains the characters it forbids.
  final emDash = String.fromCharCode(0x2014);
  final enDash = String.fromCharCode(0x2013);
  final pattern = RegExp(
    '$emDash|$enDash|\\\\u2014|\\\\u2013|\\\\u\\{2014\\}|\\\\u\\{2013\\}',
    caseSensitive: false,
  );

  List<String> offenders(String root, {required bool Function(String path) include}) {
    final dir = Directory(root);
    if (!dir.existsSync()) return ['missing directory: $root'];
    final found = <String>[];
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll(r'\', '/');
      if (!include(path)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) found.add('$path:${i + 1}: ${lines[i].trim()}');
      }
    }
    return found;
  }

  bool isDart(String path) => path.endsWith('.dart');

  test('app/lib has no em or en dashes', () {
    expect(offenders('lib', include: isDart), isEmpty);
  });

  test('vesper_core/lib has no em or en dashes', () {
    expect(offenders('../packages/vesper_core/lib', include: isDart), isEmpty);
  });

  test('the bundled Guest Vault has no em or en dashes', () {
    expect(offenders('assets/seed', include: (p) => p.endsWith('.json')), isEmpty);
  });
}
