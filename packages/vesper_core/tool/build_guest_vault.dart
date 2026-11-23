import 'dart:convert';
import 'dart:io';

import 'seed/guest_vault_source.dart';

/// Builds the bundled Guest Vault: `app/assets/seed/guest_vault.json` plus its media.
///
///     cd packages/vesper_core
///     dart run tool/build_guest_vault.dart
///
/// The output is deterministic, so rerunning it produces no diff unless the source
/// changed. `test/seed/guest_vault_test.dart` fails when the committed files are stale.
void main(List<String> args) {
  final out = Directory(args.isNotEmpty ? args.first : '../../app/assets/seed');
  final bundle = buildGuestVault();

  final map = jsonDecode(jsonEncode(bundle.snapshot.toJson())) as Map<String, dynamic>;

  // Embedding vectors stay on one line each, so the file diffs and reads sanely.
  final vectors = <String>[];
  for (final card in (map['cards'] as List).cast<Map<String, dynamic>>()) {
    final embedding = card['embedding'];
    if (embedding is Map<String, dynamic>) {
      vectors.add(jsonEncode(embedding['vector']));
      embedding['vector'] = '@@VECTOR_${vectors.length - 1}@@';
    }
  }
  var text = const JsonEncoder.withIndent('  ').convert(map);
  for (var i = 0; i < vectors.length; i++) {
    text = text.replaceFirst('"@@VECTOR_$i@@"', vectors[i]);
  }

  out.createSync(recursive: true);
  File('${out.path}/guest_vault.json').writeAsStringSync('$text\n');
  var bytes = 0;
  for (final MapEntry(key: path, value: data) in bundle.media.entries) {
    final file = File('${out.path}/$path')..createSync(recursive: true);
    file.writeAsBytesSync(data);
    bytes += data.length;
  }
  stdout.writeln(
    'Wrote ${bundle.snapshot.cards.length} cards, ${bundle.snapshot.threads.length} threads, '
    '${bundle.snapshot.actionItems.length} actions and ${bundle.media.length} media files '
    '(${(bytes / 1024).round()} KiB) to ${out.path}',
  );
}
