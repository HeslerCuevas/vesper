import 'package:flutter/foundation.dart';
import 'package:vesper_core/vesper_core.dart';

import '../dossiers/dossier_service.dart';
import 'contradiction_ingest.dart';
import 'thread_weaver.dart';

/// What happens to the rest of the vault when a card has been digested (spec 04, tasks 6 to 8):
/// it is woven into the Memory Threads, the Oracle's contradictions are checked and stored, and
/// the People Dossiers are brought up to date.
///
/// This is the `onOracle` hook of [DigestApplier], so it runs inside the transaction that
/// stores the card, for a live digestion and for a re-digestion alike. Each stage is its own
/// failure domain: a problem in one is logged and does not stop the others, and never fails the
/// digestion of the card itself (the card is the user's memory, the links are only a help).
class MemoryConnector {
  MemoryConnector({
    required this.weaver,
    required this.contradictions,
    required this.dossiers,
    void Function(String message)? log,
  }) : _log = log ?? ((m) => debugPrint('connector: $m'));

  final ThreadWeaver weaver;
  final ContradictionIngest contradictions;
  final DossierService dossiers;
  final void Function(String message) _log;

  /// Matches `DigestApplier.onOracle`. [oracle] is empty when the Oracle did not answer, and the
  /// cosine and entity links and the dossiers still apply.
  Future<void> onOracle(MemoryCard card, OracleResult oracle) async {
    await _stage('threads', () => weaver.weave(card, oracle));
    await _stage('contradictions', () => contradictions.apply(card, oracle));
    await _stage('dossiers', () => dossiers.rebuild(card, oracle));
  }

  Future<void> _stage(String name, Future<Object?> Function() body) async {
    try {
      await body();
    } on Exception catch (e) {
      _log('$name failed for the card: $e');
    }
  }
}
