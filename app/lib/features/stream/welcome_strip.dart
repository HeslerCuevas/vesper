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

  static const message =
      'This is a guest vault. Drop anything below \u2014 Vesper organizes it for you.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(welcomeVisibleProvider)) return const SizedBox.shrink();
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: VesperMetrics.s2),
                        child: Text(
                          message,
                          style: type.body.copyWith(color: VesperColors.textStrong, fontSize: 14),
                        ),
                      ),
                    ),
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
                  child: Wrap(
                    spacing: VesperMetrics.s2,
                    runSpacing: VesperMetrics.s2,
                    children: [
                      QuietButton(
                        label: 'Try a search',
                        onPressed: () {
                          final search = ref.read(searchControllerProvider.notifier)
                            ..setQuery(welcomeSearchQuery);
                          unawaited(search.flush());
                        },
                      ),
                      if (expiringId != null)
                        QuietButton(
                          label: 'Open the expiring note',
                          onPressed: () =>
                              ref.read(inspectionActionsProvider).open(context, expiringId),
                        ),
                      QuietButton(
                        label: 'Visit the Astral Sea',
                        onPressed: () => context.go(VesperSections.astralSea.path),
                      ),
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
