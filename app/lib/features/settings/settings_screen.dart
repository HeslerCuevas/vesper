import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/digest_providers.dart';
import '../../app/providers.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_switch.dart';
import '../../theme/vesper_typography.dart';
import 'demo_controls.dart';
import 'guest_vault_row.dart';
import 'vault_transfer_rows.dart';

/// Settings: sound and motion toggles (both persisted on the device), the Guest Vault reset,
/// the vault export and insights import, and the Seance Demo Controls.
///
/// From [twoColumnFrom] dp of available width the page has two balanced columns: general and
/// vault preferences on the left, the Seance Demo Controls on the right. Narrower, it is one
/// column, as before.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// The available width from which the two-column layout is used.
  static const double twoColumnFrom = 960;

  /// The widest the two-column page grows.
  static const double twoColumnMaxWidth = 1120;

  /// The widest the one-column page grows.
  static const double oneColumnMaxWidth = 560;

  /// The gap between the two columns.
  static const double columnGap = 28;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final bp = Breakpoint.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final pad = bp.isCompact ? VesperMetrics.s4 : VesperMetrics.s10;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Settings', style: type.hero),
        const SizedBox(height: VesperMetrics.s2),
        Text('A few quiet preferences, kept on this device.', style: type.body),
        const SizedBox(height: VesperMetrics.s8),
      ],
    );
    final preferences = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        const ExportVaultRow(),
        const Divider(),
        const ImportInsightsRow(),
      ],
    );
    const demo = DemoControlsPanel();
    const liveAi = LiveAiPausedNote();

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s12, pad, VesperMetrics.s12 * 2),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= twoColumnFrom;
            return Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: twoColumns ? twoColumnMaxWidth : oneColumnMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    header,
                    if (twoColumns)
                      Row(
                        key: const ValueKey('settings_two_columns'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: preferences),
                          const SizedBox(width: columnGap),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [demo, Divider(), liveAi],
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [preferences, const Divider(), demo, const Divider(), liveAi],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// "Live AI paused for today" while the outbox worker is digesting locally because the
/// service ran out of quota (design: quota exhausted). Nothing is shown otherwise.
class LiveAiPausedNote extends ConsumerWidget {
  const LiveAiPausedNote({super.key});

  static const message = 'Live AI paused for today';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final worker = ref.watch(outboxWorkerProvider);
    return ValueListenableBuilder<DateTime?>(
      valueListenable: worker.liveAiPauseChanges,
      builder: (context, _, _) {
        if (worker.liveAiPausedUntil == null) return const SizedBox.shrink();
        final type = VesperTypography.of(context);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s4),
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: type.label),
                const SizedBox(height: VesperMetrics.s1),
                Text(
                  'New memories get a quick read on this device and are digested properly when it resumes.',
                  style: type.caption,
                ),
              ],
            ),
          ),
        );
      },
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
          VesperSwitch(label: title, value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
