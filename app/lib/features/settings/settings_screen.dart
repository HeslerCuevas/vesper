import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/providers.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'guest_vault_row.dart';

/// Settings: sound and motion toggles (both persisted on the device). The Guest Vault
/// reset and the demo controls are added by tasks 9.4 and spec 05.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final bp = Breakpoint.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final pad = bp.isCompact ? VesperMetrics.s4 : VesperMetrics.s10;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s12, pad, VesperMetrics.s12 * 2),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Settings', style: type.hero),
                const SizedBox(height: VesperMetrics.s2),
                Text('A few quiet preferences, kept on this device.', style: type.body),
                const SizedBox(height: VesperMetrics.s8),
                _SettingRow(
                  title: 'Sound',
                  description: 'Soft paper, chime and ember sounds. Off until you turn it on.',
                  value: settings.audioOn,
                  onChanged: (v) => controller.setAudioOn(value: v),
                ),
                const Divider(),
                _SettingRow(
                  title: 'Reduce motion',
                  description: 'Keep mist, embers and glides still. Everything stays readable.',
                  value: settings.reducedMotion,
                  onChanged: (v) => controller.setReducedMotion(value: v),
                ),
                const Divider(),
                const GuestVaultRow(),
                const Divider(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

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
                Text(title, style: type.label),
                const SizedBox(height: VesperMetrics.s1),
                Text(description, style: type.caption),
              ],
            ),
          ),
          const SizedBox(width: VesperMetrics.s4),
          Switch(
            value: value,
            onChanged: onChanged,
            trackOutlineColor: const WidgetStatePropertyAll(VesperColors.hairline),
          ),
        ],
      ),
    );
  }
}
