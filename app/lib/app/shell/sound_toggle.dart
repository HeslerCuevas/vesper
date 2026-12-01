import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/sound/sound_engine.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../providers.dart';

/// The header sound toggle (spec 06, Requirement 2.2): a quiet outline speaker beside the
/// bell. Sound starts muted; one press unmutes it, another mutes it again. The choice is
/// the same Sound setting as in Settings, so it survives restarts.
class SoundToggle extends ConsumerWidget {
  const SoundToggle({super.key});

  static const double size = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(settingsProvider.select((s) => s.audioOn));
    return Pressable(
      onTap: () {
        // The press is the user gesture a browser needs before it allows sound.
        unawaited(ref.read(soundEngineProvider).unlock());
        unawaited(ref.read(settingsProvider.notifier).setAudioOn(value: !on));
      },
      semanticLabel: on ? 'Mute sounds' : 'Unmute sounds',
      radius: VesperMetrics.radiusControl,
      builder: (context, state) => SizedBox.square(
        dimension: size,
        child: Icon(
          on ? VesperIcons.soundOn : VesperIcons.soundOff,
          size: VesperMetrics.iconMedium,
          color: state.hovered || on ? VesperColors.textPrimary : VesperColors.textSecondary,
        ),
      ),
    );
  }
}
