import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/stream/digestion_watcher.dart';
import '../fx/ambient_clock.dart';
import '../fx/ash_stage.dart';
import '../services/sound/sound_unlock_scope.dart';
import '../theme/vesper_theme.dart';
import 'breakpoints.dart';
import 'motion.dart';
import 'router.dart';
import 'shortcuts_scope.dart';

/// The Vesper app: theme, router, breakpoints, motion policy and shortcuts.
class VesperApp extends ConsumerWidget {
  const VesperApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Fires the chime hook when a card finishes digesting (spec 02 task 3.2).
    ref.watch(digestionWatcherProvider);
    return MaterialApp.router(
      title: 'Vesper',
      debugShowCheckedModeBanner: false,
      theme: VesperTheme.dark(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => BreakpointScope.fromConstraints(
        child: PlatformMotionBridge(
          child: AmbientClockScope(
            // The first pointer or key press unlocks audio (a browser's autoplay policy).
            child: SoundUnlockScope(
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  ShortcutsScope(child: child ?? const SizedBox.shrink()),
                  // Cards that expire turn to ash here, above everything else.
                  const Positioned.fill(child: AshStage()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
