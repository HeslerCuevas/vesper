import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../theme/pressable.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_motion.dart';
import '../../theme/vesper_typography.dart';
import '../inspection/inspection_actions.dart';
import '../search/search_controller.dart';
import 'stream_providers.dart';

/// The search the first suggestion runs. It matches the bundled Guest Vault.
const welcomeSearchQuery = 'that dark purple website';

/// The first-run strip (spec 06, task 4.1, Requirement 4): one line that says what this place is,
/// and three things to try. It sits above the stream and never covers it or the capture dock
/// (GR-02), it closes with one tap, and it never comes back once closed.
class WelcomeStrip extends ConsumerWidget {
  const WelcomeStrip({super.key});

  /// The gap between the welcome buttons.
  static const double buttonGap = 12;

  static const message =
      'This is a guest vault. Drop anything below, and Vesper organizes it for you.';

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      BannerCollapse(visible: ref.watch(welcomeVisibleProvider), child: const _WelcomeBody());
}

class _WelcomeBody extends ConsumerWidget {
  const _WelcomeBody();

  static const buttonGap = WelcomeStrip.buttonGap;
  static const message = WelcomeStrip.message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    // The memory that is about to fade, if it has not gone yet.
    final expiringId = ref.watch(
      allCardsProvider.select((a) => a.value?.where((c) => c.expiresAt != null).firstOrNull?.id),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s4),
      child: Semantics(
        container: true,
        label: 'Welcome',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: VesperColors.surface,
            borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
            border: Border.all(color: VesperColors.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              VesperMetrics.s4,
              VesperMetrics.s3,
              VesperMetrics.s1,
              VesperMetrics.s3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        message,
                        style: type.body.copyWith(color: VesperColors.textStrong, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: VesperMetrics.s2),
                    Pressable(
                      onTap: () => unawaited(ref.read(settingsProvider.notifier).dismissWelcome()),
                      semanticLabel: 'Dismiss the welcome',
                      builder: (context, state) => SizedBox.square(
                        dimension: VesperMetrics.minTouchTarget - 8,
                        child: Icon(
                          VesperIcons.close,
                          size: VesperMetrics.iconSmall,
                          color: state.hovered
                              ? VesperColors.textPrimary
                              : VesperColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: VesperMetrics.s2),
                Padding(
                  padding: const EdgeInsets.only(right: VesperMetrics.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      () {
                        final search = QuietButton(
                          label: 'Try a search',
                          expand: true,
                          onPressed: () {
                            final search = ref.read(searchControllerProvider.notifier)
                              ..setQuery(welcomeSearchQuery);
                            unawaited(search.flush());
                          },
                        );
                        final explore = QuietButton(
                          label: 'Explore Constellations',
                          expand: true,
                          onPressed: () => context.go(VesperSections.astralSea.path),
                        );
                        // On narrow phones the two labels cannot share one row without ellipsis.
                        if (MediaQuery.sizeOf(context).width < 430) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [search, const SizedBox(height: 8), explore],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: search),
                            const SizedBox(width: buttonGap),
                            Expanded(child: explore),
                          ],
                        );
                      }(),
                      if (expiringId != null) ...[
                        const SizedBox(height: buttonGap),
                        QuietButton(
                          label: 'Open the expiring note',
                          expand: true,
                          onPressed: () =>
                              ref.read(inspectionActionsProvider).open(context, expiringId),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
