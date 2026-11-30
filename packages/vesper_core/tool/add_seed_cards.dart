import 'dart:convert';
import 'dart:io';

import 'seed/guest_vault_source.dart';

/// Adds memories that are new in the typed seed to `app/assets/seed/guest_vault.json` without
/// running the crew (spec 04, task 12.1).
///
///     cd packages/vesper_core
///     dart run tool/export_seed_source.dart   # the crew's input and the media files
///     dart run tool/add_seed_cards.dart       # this
///
/// Every memory already in the asset keeps exactly what the crew wrote (headline, summary, tags,
/// mood, Titan embedding). A memory the asset does not have yet takes its hand-digested fields
/// from the typed source, with the local hash embedding, until `npm run seed` digests it for
/// real. Everything the crew does not write (threads, actions, dossiers, notifications, media and
/// the seed version) is taken from the typed source, as `guest_vault_test.dart` requires.
void main(List<String> args) {
  final asset = File(args.isNotEmpty ? args.first : '../../app/assets/seed/guest_vault.json');
  final bundle = buildGuestVault();
  final fresh = jsonDecode(jsonEncode(bundle.snapshot.toJson())) as Map<String, dynamic>;
  final old = jsonDecode(asset.readAsStringSync()) as Map<String, dynamic>;
  final oldCards = {
    for (final c in (old['cards'] as List).cast<Map<String, dynamic>>()) c['id'] as String: c,
  };

  var added = 0;
  final cards = <Map<String, dynamic>>[];
  for (final card in (fresh['cards'] as List).cast<Map<String, dynamic>>()) {
    final kept = oldCards[card['id']];
    if (kept == null) added++;
    cards.add(kept ?? card);
  }
  final merged = <String, dynamic>{...fresh, 'cards': cards};

  // Embedding vectors stay on one line each, as in the crew's output.
  final vectors = <String>[];
  for (final card in cards) {
    final embedding = card['embedding'];
    if (embedding is Map<String, dynamic>) {
      vectors.add(jsonEncode(embedding['vector']));
      embedding['vector'] = '@@VECTOR_${vectors.length - 1}@@';
    }
  }
  var text = const JsonEncoder.withIndent('  ').convert(merged);
  for (var i = 0; i < vectors.length; i++) {
    text = text.replaceFirst('"@@VECTOR_$i@@"', vectors[i]);
  }
  asset.writeAsStringSync('$text\n');
  stdout.writeln('Kept ${cards.length - added} digested cards, added $added: ${asset.path}');
}
