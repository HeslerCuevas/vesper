import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../data/vault/vault_archive_saver.dart';
import 'settings_action_row.dart';
import 'vault_transfer_providers.dart';

/// "Export vault" (spec 06, Requirement 5.1): the whole vault as one zip, a `VaultSnapshot` JSON
/// and every original, for the Seance Crew running on the person's own machine.
class ExportVaultRow extends ConsumerStatefulWidget {
  const ExportVaultRow({super.key});

  static const title = 'Export vault';
  static const button = 'Export';

  @override
  ConsumerState<ExportVaultRow> createState() => _ExportVaultRowState();
}

class _ExportVaultRowState extends ConsumerState<ExportVaultRow> {
  bool _working = false;
  String? _message;

  Future<void> _export() async {
    setState(() {
      _working = true;
      _message = null;
    });
    String message;
    try {
      final export = await ref.read(vaultExporterProvider).build();
      final saved = await ref
          .read(vaultArchiveSaverProvider)
          .save(fileName: export.fileName, bytes: export.bytes);
      message = saved
          ? 'Exported ${_count(export.cards, 'memory', 'memories')} and '
                '${_count(export.media, 'original', 'originals')}.'
          : 'Export cancelled.';
    } on Object {
      message = 'The export failed. Nothing was changed.';
    }
    if (!mounted) return;
    setState(() {
      _working = false;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) => SettingsActionRow(
    title: ExportVaultRow.title,
    description:
        'Save every memory and original as one zip. Give its vault.json to the Seance '
        'Crew on your own machine.',
    button: _working ? 'Exporting' : ExportVaultRow.button,
    onPressed: _working ? null : _export,
    message: _message,
  );
}

/// "Import insights" (spec 06, Requirement 5.3): reads the `.vesper-insights.json` the Seance
/// Crew wrote and adds what it found. Nothing you saved is changed or deleted.
class ImportInsightsRow extends ConsumerStatefulWidget {
  const ImportInsightsRow({super.key});

  static const title = 'Import insights';
  static const button = 'Choose file';

  @override
  ConsumerState<ImportInsightsRow> createState() => _ImportInsightsRowState();
}

class _ImportInsightsRowState extends ConsumerState<ImportInsightsRow> {
  bool _working = false;
  String? _message;

  Future<void> _import() async {
    setState(() {
      _working = true;
      _message = null;
    });
    String? message;
    try {
      final picked = await ref.read(insightsFilePickerProvider).pick();
      if (picked != null) {
        final report = await ref.read(insightsImporterProvider).importText(picked.text);
        message = report.summary;
      }
    } on InsightsFormatException catch (e) {
      message = 'That is not a Vesper insights file: ${e.problems.first}. Nothing was changed.';
    } on Object {
      message = 'The import stopped. What was added is kept, and importing again finishes it.';
    }
    if (!mounted) return;
    setState(() {
      _working = false;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) => SettingsActionRow(
    title: ImportInsightsRow.title,
    description:
        'Add what the Seance Crew found: links, contradictions, traits and echoes. It only '
        'adds. Your memories and edits stay as they are.',
    button: _working ? 'Importing' : ImportInsightsRow.button,
    onPressed: _working ? null : _import,
    message: _message,
  );
}

String _count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
