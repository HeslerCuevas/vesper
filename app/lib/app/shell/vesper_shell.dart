import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/astral/astral_providers.dart';
import '../../features/capture/capture_controller.dart';
import '../../features/compile/selection_bar.dart';
import '../../features/grimoire/grimoire_providers.dart';
import '../../features/inspection/inspection_view.dart';
import '../../features/notifications/notification_center.dart';
import '../../features/notifications/notification_toast.dart';
import '../../theme/vesper_metrics.dart';
import '../breakpoints.dart';
import '../providers.dart';
import '../sections.dart';
import 'bottom_nav.dart';
import 'icon_rail.dart';
import 'sidebar.dart';
import 'sound_toggle.dart';
import 'storage_banner.dart';

/// The responsive frame around every section: a translucent bottom bar on phones, an
/// icon rail on tablets, and the 232 dp sidebar plus the inspection pane on desktop.
class VesperShell extends ConsumerWidget {
  const VesperShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _go(int index) =>
      navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bp = Breakpoint.of(context);
    // A microphone or recorder problem shows once in a snackbar. It never blocks capture.
    ref.listen(captureControllerProvider.select((s) => s.alert), (_, alert) {
      if (alert == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(alert)));
      ref.read(captureControllerProvider.notifier).clearAlert();
    });
    final index = navigationShell.currentIndex;
    final streamIndex = VesperSections.all.indexOf(VesperSections.stream);
    final content = Stack(
      children: [
        Positioned.fill(
          child: Column(
            children: [
              const StorageBanner(),
              Expanded(child: navigationShell),
            ],
          ),
        ),
        // The Compile bar floats above everything while two or more memories are picked.
        const Positioned.fill(child: SelectionBar()),
        // Phones have no sidebar or rail, so the sound toggle and the bell sit in the top corner.
        // The Stream carries them inside its own top bar, so they never cover its buttons.
        if (bp.isCompact && index != streamIndex)
          Positioned(
            top: MediaQuery.paddingOf(context).top,
            right: VesperMetrics.s1,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [SoundToggle(), NotificationBell()],
            ),
          ),
        // An alert that just came due.
        const Positioned.fill(child: NotificationToastHost()),
      ],
    );
    final astralIndex = VesperSections.all.indexOf(VesperSections.astralSea);
    final grimoireIndex = VesperSections.all.indexOf(VesperSections.grimoire);

    switch (bp) {
      case Breakpoint.compact:
        return Scaffold(
          extendBody: true,
          body: content,
          // The capture dock rises with the keyboard; the bar steps aside meanwhile.
          bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
              ? null
              : VesperBottomNav(
                  currentIndex: index < VesperSections.bottomBar.length ? index : -1,
                  onSelect: _go,
                ),
        );
      case Breakpoint.medium:
        return Scaffold(
          body: Row(
            children: [
              VesperIconRail(currentIndex: index, onSelect: _go),
              Expanded(child: content),
            ],
          ),
        );
      case Breakpoint.expanded:
      case Breakpoint.large:
        return Scaffold(
          body: Row(
            children: [
              VesperSidebar(
                currentIndex: index,
                onSelect: _go,
                onOpenCard: (id) {
                  ref.read(selectedCardIdProvider.notifier).select(id);
                  _go(streamIndex);
                },
              ),
              Expanded(child: content),
              // The stream always has the pane. The Astral Sea and the Grimoire show it once a
              // memory was opened from them.
              if (index == streamIndex ||
                  (index == astralIndex && ref.watch(astralInspectingProvider)) ||
                  (index == grimoireIndex && ref.watch(grimoireInspectingProvider)))
                const InspectionView(),
            ],
          ),
        );
    }
  }
}
