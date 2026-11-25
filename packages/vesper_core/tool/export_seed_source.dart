import 'dart:convert';
import 'dart:io';

import 'seed/guest_vault_source.dart';

/// Exports the typed Phase 1 seed definitions as the crew's input (spec 02 task 9.2).
///
///     cd packages/vesper_core
///     dart run tool/export_seed_source.dart
///
/// Writes two things, both deterministic:
///
/// - `crew/seed/guest_vault.source.json`: the authored vault (cards, raw inputs, context
///   stamps, threads, actions, dossiers) with the hand-written digestion. `npm run seed`
///   digests it with the Seance Crew. It is generated, never edited by hand.
/// - `app/assets/seed/media/*`: the generated PNG and WAV originals.
///
/// `app/assets/seed/guest_vault.json` is NOT written here. It is the crew's output, written
/// by `npm run seed` from the file above.
void main(List<String> args) {
  final sourceOut = File(args.isNotEmpty ? args.first : '../../crew/seed/guest_vault.source.json');
  final assets = Directory(args.length > 1 ? args[1] : '../../app/assets/seed');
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

  sourceOut
    ..createSync(recursive: true)
    ..writeAsStringSync('$text\n');
  var bytes = 0;
  for (final MapEntry(key: path, value: data) in bundle.media.entries) {
    final file = File('${assets.path}/$path')..createSync(recursive: true);
    file.writeAsBytesSync(data);
    bytes += data.length;
  }
  stdout.writeln(
    'Wrote ${bundle.snapshot.cards.length} cards, ${bundle.snapshot.threads.length} threads, '
    '${bundle.snapshot.actionItems.length} actions and ${bundle.media.length} media files '
    '(${(bytes / 1024).round()} KiB): source to ${sourceOut.path}, media to ${assets.path}',
  );
}
