import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// GR-03 by construction: nothing in lib/ may delete a card except
/// `CardRepository.deleteExpiredCard`. Generated code is exempt (it only defines
/// the API). Anything else that deletes from `cards` fails this test.
void main() {
  test('only card_repository.dart deletes cards', () {
    final patterns = [
      RegExp(r'delete\(\s*(_?db\.)?cards\s*\)'),
      RegExp(r'DELETE\s+FROM\s+cards\b(?!_fts)', caseSensitive: false),
      RegExp(r'\bcards\b[^;\n]*\.(deleteWhere|deleteOne|deleteAll)\('),
      RegExp(r'managers\.cards[^;\n]*\.delete\('),
      RegExp(r'DROP\s+TABLE\s+cards\b', caseSensitive: false),
    ];
    final offenders = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') && !path.endsWith('.drift')) continue;
      if (path.endsWith('.g.dart')) continue;
      if (path.endsWith('lib/data/cards/card_repository.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (patterns.any((p) => p.hasMatch(lines[i]))) offenders.add('$path:${i + 1}');
      }
    }
    expect(offenders, isEmpty, reason: 'Card deletion outside the guarded path');
  });

  test('card_repository.dart deletes cards in exactly one place', () {
    final source = File('lib/data/cards/card_repository.dart').readAsStringSync();
    expect(RegExp(r'delete\(_db\.cards\)').allMatches(source), hasLength(1));
  });
}
