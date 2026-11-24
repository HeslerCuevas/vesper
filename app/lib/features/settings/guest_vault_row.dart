import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/seed/seed_importer.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// "Reset Guest Vault" (Requirement 6.5): puts the sample memories back as they were,
/// after an explicit confirmation. It is a settings action, so a confirmation dialog is
/// fine here (GR-02 is about capture). Nothing is deleted: memories the user wrote
/// themselves stay exactly as they are (GR-03).
class GuestVaultRow extends ConsumerStatefulWidget {
  const GuestVaultRow({super.key});

  @override
  ConsumerState<GuestVaultRow> createState() => _GuestVaultRowState();
}

class _GuestVaultRowState extends ConsumerState<GuestVaultRow> {
  bool _working = false;
  String? _message;

  Future<void> _reset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const _ConfirmReset(),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _working = true;
      _message = null;
    });
    final result = await ref.read(seedImporterProvider).restore();
    if (!mounted) return;
    setState(() {
      _working = false;
      _message = switch (result.outcome) {
        SeedOutcome.imported => 'The Guest Vault is back as it was.',
        SeedOutcome.skipped => 'The Guest Vault is already up to date.',
        SeedOutcome.failed => 'The Guest Vault could not be restored. Nothing was changed.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reset Guest Vault', style: type.label),
                const SizedBox(height: VesperMetrics.s1),
                Text(
                  'Put the sample memories back as they were, with fresh dates. '
                  'Anything you wrote yourself stays.',
                  style: type.caption,
                ),
                if (_message != null) ...[
                  const SizedBox(height: VesperMetrics.s2),
                  Text(_message!, style: type.caption.copyWith(color: type.label.color)),
                ],
              ],
            ),
          ),
          const SizedBox(width: VesperMetrics.s4),
          QuietButton(label: _working ? 'Resetting' : 'Reset', onPressed: _working ? null : _reset),
        ],
      ),
    );
  }
}

class _ConfirmReset extends StatelessWidget {
  const _ConfirmReset();

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return AlertDialog(
      title: Text('Reset the Guest Vault?', style: type.drawerTitle),
      content: Text(
        'The sample memories return to how they started, including any you edited, pinned '
        'or finished. Memories you wrote yourself are not touched.',
        style: type.bodyLarge,
      ),
      actions: [
        QuietButton(label: 'Cancel', onPressed: () => Navigator.of(context).pop(false)),
        QuietButton(label: 'Reset', onPressed: () => Navigator.of(context).pop(true)),
      ],
    );
  }
}
