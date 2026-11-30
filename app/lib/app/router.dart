import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/dossiers/dossier_detail_screen.dart';
import '../features/dossiers/dossiers_screen.dart';
import '../features/inspection/card_detail_screen.dart';
import '../features/placeholders/placeholder_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/stream/stream_screen.dart';
import '../theme/vesper_metrics.dart';
import 'motion.dart';
import 'sections.dart';
import 'shell/vesper_shell.dart';

/// The root navigator, for dialogs opened from outside the widget tree (shortcuts).
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Builds the app router: one stateful shell with a branch per section, plus the
/// full-screen card route used on phones. Each branch keeps its own state.
GoRouter buildRouter({String initialLocation = '/stream'}) => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => VesperShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: VesperSections.stream.path, builder: (c, s) => const StreamScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: VesperSections.grimoire.path,
              builder: (c, s) => const PlaceholderScreen(
                title: 'Temporal Grimoire',
                line: 'Dates, tasks and reminders from your memories will gather here.',
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: VesperSections.astralSea.path,
              builder: (c, s) => const PlaceholderScreen(
                title: 'Astral Sea',
                line: 'A map of everything you kept, grouped by what it is about.',
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: VesperSections.dossiers.path,
              builder: (c, s) => const DossiersScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (c, s) => DossierDetailScreen(dossierId: s.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: VesperSections.settings.path, builder: (c, s) => const SettingsScreen()),
          ],
        ),
      ],
    ),
    // Phones open a memory full screen, above the shell.
    GoRoute(
      path: '/card/:id',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (context, state) {
        final reduced = ProviderScope.containerOf(context).read(motionPolicyProvider).isReduced;
        final duration = reduced ? Duration.zero : VesperMetrics.standard;
        return CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          child: CardDetailScreen(cardId: state.pathParameters['id']!),
          transitionsBuilder: (context, animation, secondary, child) {
            final curved = CurvedAnimation(parent: animation, curve: VesperMetrics.standardCurve);
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
      },
    ),
  ],
);

final routerProvider = Provider<GoRouter>((ref) {
  final router = buildRouter();
  ref.onDispose(router.dispose);
  return router;
});
