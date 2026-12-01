import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/digest_providers.dart';
import '../../app/providers.dart';
import '../../data/insights/insights_importer.dart';
import '../../data/threads/contradiction_ingest.dart';
import '../../data/threads/thread_weaver.dart';
import '../../data/vault/vault_exporter.dart';
import '../actions/action_providers.dart';
import '../notifications/notification_providers.dart';

/// A file the person chose, read as text.
class PickedInsights {
  const PickedInsights({required this.name, required this.text});

  final String name;
  final String text;
}

/// Chooses an insights file, behind an interface so tests need no file dialog.
abstract class InsightsFilePicker {
  /// The chosen file, or null when the person cancelled.
  Future<PickedInsights?> pick();
}

class SystemInsightsFilePicker implements InsightsFilePicker {
  const SystemInsightsFilePicker();

  @override
  Future<PickedInsights?> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      dialogTitle: 'Import insights',
    );
    if (files.isEmpty) return null;
    final file = files.first;
    final bytes = await file.readAsBytes();
    // A file this large cannot be an insights file; do not decode it.
    if (bytes.length > InsightsFile.maxChars) {
      throw const InsightsFormatException(['the file is larger than 2 MB']);
    }
    return PickedInsights(name: file.name, text: utf8.decode(bytes, allowMalformed: true));
  }
}

final insightsFilePickerProvider = Provider<InsightsFilePicker>(
  (ref) => const SystemInsightsFilePicker(),
);

final vaultExporterProvider = Provider<VaultExporter>(
  (ref) => VaultExporter(
    database: ref.watch(databaseProvider),
    cards: ref.watch(cardRepositoryProvider),
    media: ref.watch(mediaStoreProvider),
    dossiers: ref.watch(dossierServiceProvider),
    notifications: ref.watch(notificationRepositoryProvider),
    loadItems: () => ref.read(actionItemRepositoryProvider).watchAll().first,
  ),
);

final insightsImporterProvider = Provider<InsightsImporter>(
  (ref) => InsightsImporter(
    database: ref.watch(databaseProvider),
    cards: ref.watch(cardRepositoryProvider),
    weaver: ThreadWeaver(ref.watch(databaseProvider)),
    contradictions: ContradictionIngest(
      ref.watch(databaseProvider),
      ref.watch(cardRepositoryProvider),
    ),
    dossiers: ref.watch(dossierServiceProvider),
    notifications: ref.watch(notificationSchedulerProvider),
  ),
);
