import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../app/motion.dart';
import '../../app/router.dart';
import '../../data/notifications/system_notifier.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../compile/compile_sheet.dart';
import '../stream/card_view_model.dart' show cardViewModelProvider;
import '../stream/quiet_timestamp.dart';
import 'notification_providers.dart';

/// The Notification Bell (spec 05, Requirement 6.1): a quiet outline bell with the unread
/// count in a small terracotta badge. It opens the Notification Center.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  static const double size = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationCountProvider);
    final type = VesperTypography.of(context);
    final label = unread == 0 ? 'Notifications' : 'Notifications, $unread unread';
    return Pressable(
      onTap: () => showNotificationCenter(context, ref),
      semanticLabel: label,
      radius: VesperMetrics.radiusControl,
      builder: (context, state) => SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              unread == 0 ? VesperIcons.bell : VesperIcons.bellUnread,
              size: VesperMetrics.iconMedium,
              color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
            ),
            if (unread > 0)
              Positioned(
                top: 3,
                right: 1,
                child: Container(
                  key: const ValueKey('bell_badge'),
                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  // The deeper terracotta with a white count, 5.05:1 (the raw accent made 3.5:1).
                  decoration: BoxDecoration(
                    color: VesperColors.accentFill,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: type.caption.copyWith(
                      fontSize: 10,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: VesperColors.onAccentFill,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens the Notification Center: a sheet on phones, a popover beside the navigation on wider
/// layouts.
Future<void> showNotificationCenter(BuildContext context, WidgetRef ref) {
  final bp = Breakpoint.of(context);
  if (bp.isCompact) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: VesperColors.surface,
      barrierColor: VesperColors.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VesperMetrics.radiusCard)),
        side: BorderSide(color: VesperColors.hairline),
      ),
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.8),
        child: const NotificationCenterPanel(sheet: true),
      ),
    );
  }
  final left = bp.hasSidebar ? VesperMetrics.sidebarWidth + VesperMetrics.s2 : 80.0;
  return showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Close notifications',
    barrierColor: Colors.transparent,
    transitionDuration: ref.read(motionPolicyProvider).isReduced
        ? Duration.zero
        : VesperMetrics.micro,
    transitionBuilder: (context, animation, secondary, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (dialog, _, _) => Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: EdgeInsets.only(left: left, top: VesperMetrics.s6),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: MediaQuery.sizeOf(dialog).height * 0.7,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: VesperColors.surface,
              borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
              border: Border.all(color: VesperColors.hairline),
            ),
            child: const Material(
              type: MaterialType.transparency,
              child: NotificationCenterPanel(),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The Notification Center: alerts newest first, each with the memory it is about one tap
/// away. Permission for alerts outside the app is asked for here and nowhere else.
class NotificationCenterPanel extends ConsumerWidget {
  const NotificationCenterPanel({this.sheet = false, super.key});

  /// Shown as the phone's bottom sheet: it gets a grabber on top and a Close button, the two
  /// ways a thumb knows to dismiss it.
  final bool sheet;

  /// The grabber's size: wide enough to see, thin enough to stay quiet.
  static const grabberSize = Size(36, 4);
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final sent = ref.watch(sentNotificationsProvider);
    final unread = ref.watch(unreadNotificationCountProvider);
    final permission = ref.watch(systemPermissionProvider);
    final system = ref.read(systemNotifierProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        VesperMetrics.s4,
        sheet ? VesperMetrics.s2 : VesperMetrics.s4,
        VesperMetrics.s4,
        VesperMetrics.s4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sheet)
            // The sheet also drags down to close, and says so with a handle.
            Center(
              child: ExcludeSemantics(
                child: Container(
                  key: const ValueKey('notification_grabber'),
                  width: grabberSize.width,
                  height: grabberSize.height,
                  decoration: BoxDecoration(
                    color: VesperColors.mist.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(grabberSize.height / 2),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Semantics(header: true, child: Text('Notifications', style: type.cardTitle)),
              ),
              if (unread > 0)
                ActionControlButton(
                  label: 'Mark all read',
                  onPressed: () => ref
                      .read(notificationRepositoryProvider)
                      .markAllRead(ref.read(notificationClockProvider)),
                ),
              if (sheet)
                Pressable(
                  onTap: () => Navigator.of(context, rootNavigator: true).maybePop(),
                  semanticLabel: 'Close notifications',
                  builder: (context, state) => SizedBox.square(
                    dimension: VesperMetrics.minTouchTarget,
                    child: Icon(
                      VesperIcons.close,
                      size: VesperMetrics.iconMedium,
                      color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          if (permission == SystemPermission.notAsked) ...[
            const SizedBox(height: VesperMetrics.s3),
            Text('Get these outside the app too.', style: type.caption),
            const SizedBox(height: VesperMetrics.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionControlButton(
                label: system.enableLabel,
                icon: VesperIcons.bell,
                onPressed: () => ref.read(systemPermissionProvider.notifier).request(),
              ),
            ),
          ] else if (permission == SystemPermission.denied) ...[
            const SizedBox(height: VesperMetrics.s3),
            Row(
              children: [
                const Icon(
                  VesperIcons.bellOff,
                  size: VesperMetrics.iconSmall,
                  color: VesperColors.textSecondary,
                ),
                const SizedBox(width: VesperMetrics.s2),
                Expanded(
                  child: Text(
                    'Alerts outside the app are off. They still appear here.',
                    style: type.caption,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: VesperMetrics.s3),
          if (sent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s4),
              child: Text(
                'Nothing yet. Deadlines and memories about to fade will show up here.',
                style: type.body,
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: sent.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, thickness: 1, color: VesperColors.hairline),
                itemBuilder: (context, i) =>
                    NotificationRow(key: ValueKey('notification_${sent[i].id}'), event: sent[i]),
              ),
            ),
        ],
      ),
    );
  }
}

/// One alert: an unread mark, the title, the one-sentence context, when it came, and the way
/// to its memory (or Review and Compile, for a Memory Echo digest).
class NotificationRow extends ConsumerWidget {
  const NotificationRow({required this.event, super.key});

  final NotificationEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final now = ref.watch(notificationClockProvider);
    final headline = ref.watch(cardViewModelProvider(event.sourceCardId).select((m) => m?.title));
    final repo = ref.read(notificationRepositoryProvider);
    final navigator = ref.read(notificationNavigatorProvider);
    final isDigest = event.type == NotificationType.resurfaceDigest;
    final ids = event.relatedCardIds ?? [event.sourceCardId];

    void close() => Navigator.of(context, rootNavigator: true).maybePop();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: VesperMetrics.s4,
            child: event.read
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Semantics(
                      label: 'Unread',
                      child: Container(
                        key: const ValueKey('unread_dot'),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: VesperColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, style: type.label.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(event.contextLine, style: type.body.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(quietTimestamp(event.scheduledFor, now: now), style: type.caption),
                const SizedBox(height: VesperMetrics.s2),
                Wrap(
                  spacing: VesperMetrics.s2,
                  runSpacing: VesperMetrics.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isDigest) ...[
                      ActionControlButton(
                        label: 'Review',
                        semanticLabel: 'Review these memories',
                        onPressed: () {
                          repo.markRead(event.id);
                          close();
                          navigator.reviewCards(ids);
                        },
                      ),
                      ActionControlButton(
                        label: 'Compile',
                        semanticLabel: 'Compile these memories',
                        onPressed: () {
                          repo.markRead(event.id);
                          close();
                          navigator.selectForCompile(ids);
                          final root = rootNavigatorKey.currentContext;
                          if (root != null && root.mounted) {
                            startCompile(root, ref, CompileMode.outline);
                          }
                        },
                      ),
                    ] else
                      ActionControlButton(
                        label: headline == null ? 'Open memory' : 'Open: ${_short(headline)}',
                        icon: VesperIcons.openOriginal,
                        semanticLabel: 'Open the memory ${headline ?? ''}'.trim(),
                        onPressed: () {
                          repo.markRead(event.id);
                          close();
                          navigator.openCard(event.sourceCardId);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [text] cut to a short control label, with an ellipsis when it was longer.
String _short(String text, [int max = 28]) {
  final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return clean.length <= max ? clean : '${clean.substring(0, max - 1).trimRight()}\u2026';
}
