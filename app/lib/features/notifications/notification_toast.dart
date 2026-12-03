import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/motion.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'notification_providers.dart';

/// The foreground toast of an alert that just came due (spec 05, Requirement 6.1). It shows
/// the title and the one-sentence context, opens the memory when tapped, and leaves by itself
/// after a few seconds. It floats at the top of the screen above the content.
class NotificationToastHost extends ConsumerWidget {
  const NotificationToastHost({super.key});

  /// Height of the top header bar plus the search input, below the status bar inset.
  static const double headerClearance = 68;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(toastProvider);
    final reduced = ref.watch(motionPolicyProvider).isReduced;
    // Below the header bar and the search input, so the top controls stay tappable.
    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + headerClearance),
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(VesperMetrics.s3),
          child: AnimatedSwitcher(
            duration: reduced ? Duration.zero : VesperMetrics.standard,
            child: event == null
                ? const SizedBox.shrink(key: ValueKey('no_toast'))
                : _Toast(key: ValueKey('toast_${event.id}'), event: event),
          ),
        ),
      ),
    );
  }
}

class _Toast extends ConsumerWidget {
  const _Toast({required this.event, super.key});

  final NotificationEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    void open() {
      ref.read(notificationRepositoryProvider).markRead(event.id);
      ref.read(toastProvider.notifier).dismiss();
      final isDigest = event.type == NotificationType.resurfaceDigest;
      final navigator = ref.read(notificationNavigatorProvider);
      if (isDigest) {
        navigator.reviewCards(event.relatedCardIds ?? [event.sourceCardId]);
      } else {
        navigator.openCard(event.sourceCardId);
      }
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Semantics(
        liveRegion: true,
        container: true,
        label: '${event.title}. ${event.contextLine}',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: VesperColors.elevated,
            borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
            border: Border.all(color: VesperColors.hairline),
          ),
          // IntrinsicHeight: the toast is as tall as its text, never the height of the screen.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Pressable(
                    onTap: open,
                    semanticLabel: 'Open: ${event.title}',
                    builder: (context, state) => Padding(
                      padding: const EdgeInsets.all(VesperMetrics.s3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2, right: VesperMetrics.s3),
                            child: Icon(
                              VesperIcons.bell,
                              size: VesperMetrics.iconMedium,
                              color: VesperColors.accentText,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  event.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.label.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  event.contextLine,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Pressable(
                  onTap: ref.read(toastProvider.notifier).dismiss,
                  semanticLabel: 'Dismiss notification',
                  builder: (context, state) => const SizedBox.square(
                    dimension: VesperMetrics.minTouchTarget - 8,
                    child: Icon(
                      VesperIcons.close,
                      size: VesperMetrics.iconSmall,
                      color: VesperColors.textSecondary,
                    ),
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
