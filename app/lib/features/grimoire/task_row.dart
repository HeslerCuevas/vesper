import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../data/actions/action_command_bus.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../actions/action_providers.dart';
import '../actions/action_text.dart';
import '../inspection/inspection_actions.dart';
import '../microsteps/goal_steps_panel.dart';
import '../stream/card_view_model.dart';
import '../stream/media_providers.dart';
import '../stream/quiet_timestamp.dart';
import 'grimoire_providers.dart';

/// Opens the memory [cardId] the way this layout reads one: the inspection pane beside the
/// Grimoire on desktop, a sheet on tablets, a full-screen route on phones (spec 05, 2.3).
void openSourceCard(BuildContext context, WidgetRef ref, String cardId) {
  if (Breakpoint.of(context).hasSidebar) ref.read(grimoireInspectingProvider.notifier).open();
  ref.read(inspectionActionsProvider).open(context, cardId);
}

/// A small look at the memory a task came from: its thumbnail (or the glyph of its kind)
/// and its headline. One tap opens it in the inspection view.
class SourceCardPeek extends ConsumerWidget {
  const SourceCardPeek({required this.cardId, this.thumbnail = true, super.key});

  final String cardId;

  /// Draw the 36 dp thumbnail or glyph. Off, the peek is a quiet link line.
  final bool thumbnail;

  static const double thumbSize = 36;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(cardViewModelProvider(cardId));
    if (model == null) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    return Pressable(
      onTap: () => openSourceCard(context, ref, cardId),
      semanticLabel: 'Open the memory: ${model.title}',
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (thumbnail)
              _Thumb(model: model)
            else
              Icon(
                _glyphFor(model),
                size: VesperMetrics.iconSmall,
                color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
              ),
            const SizedBox(width: VesperMetrics.s2),
            Flexible(
              child: Text(
                model.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.caption.copyWith(
                  color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
                  fontSize: thumbnail ? 13 : 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The glyph that stands for what kind of memory it is.
  static IconData _glyphFor(CardViewModel model) {
    if (model.voice != null) return VesperIcons.voice;
    if (model.imageMediaId != null) return VesperIcons.image;
    if (model.link != null) return VesperIcons.link;
    if (model.table != null) return VesperIcons.table;
    return VesperIcons.note;
  }
}

class _Thumb extends ConsumerWidget {
  const _Thumb({required this.model});

  final CardViewModel model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glyph = SourceCardPeek._glyphFor(model);
    Widget placeholder() => ColoredBox(
      color: VesperColors.elevated,
      child: Center(child: Icon(glyph, size: VesperMetrics.iconSmall)),
    );
    final mediaId = model.imageMediaId;
    return ClipRRect(
      borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
      child: SizedBox.square(
        dimension: SourceCardPeek.thumbSize,
        child: mediaId == null
            ? placeholder()
            : ref
                  .watch(mediaBytesProvider(mediaId))
                  .when(
                    data: (bytes) => Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      cacheWidth: 96,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stack) => placeholder(),
                    ),
                    loading: placeholder,
                    error: (error, stack) => placeholder(),
                  ),
      ),
    );
  }
}

/// The round tick of a to-do: an outline ring that fills with a check on hover and press.
/// One tap marks the task done.
class CompleteRing extends StatelessWidget {
  const CompleteRing({required this.label, required this.onPressed, this.done = false, super.key});

  final String label;
  final VoidCallback? onPressed;
  final bool done;

  static const double size = 22;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onPressed,
    semanticLabel: label,
    radius: size,
    builder: (context, state) => SizedBox.square(
      dimension: VesperMetrics.minTouchTarget - 8,
      child: Center(
        child: CustomPaint(
          size: const Size.square(size),
          painter: _RingPainter(
            color: done || state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
          ),
          child: SizedBox.square(
            dimension: size,
            child: done || state.hovered
                ? const Icon(VesperIcons.done, size: 14, color: VesperColors.textPrimary)
                : null,
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color;
}

/// One to-do or calendar entry: the ring that completes it, its title and context, when it
/// is due and where it came from, and the one-tap overrides (spec 05, Requirements 3.2, 4.1):
/// `+1 day`, `+1 week`, `Reschedule` and `Dismiss`. No dialog, no form; `Undo` is offered for
/// five seconds by the bar at the foot of the Grimoire.
///
/// On a phone the row also swipes: right completes, left moves it one day later.
class TaskRow extends ConsumerWidget {
  const TaskRow({
    required this.item,
    this.thumbnail = false,
    this.dense = false,
    this.sayUndated = true,
    super.key,
  });

  final ActionItem item;

  /// Say "No date yet" on a task without a date. Off under the Someday heading, which already
  /// says it, so those rows read as a clean list of titles instead of a column of repeats.
  final bool sayUndated;

  /// Show the source card as a thumbnail peek (the day panel) rather than a quiet link.
  final bool thumbnail;

  /// Tighter spacing, for the narrow desktop pane.
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final now = ref.watch(minuteNowProvider);
    final controller = ref.read(actionItemsControllerProvider.notifier);
    final due = item.dueDate;
    final urgent = due != null && CalendarIndex.markFor(due, now: now) == CalendarMark.urgent;
    final compact = Breakpoint.of(context).isCompact;

    final body = Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? VesperMetrics.s1 : VesperMetrics.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompleteRing(
            label: 'Mark done: ${item.title}',
            onPressed: () => controller.markDone(item),
          ),
          const SizedBox(width: VesperMetrics.s1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: VesperMetrics.s2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: type.bodyLarge.copyWith(fontSize: 15, height: 1.4)),
                  if (item.contextSnippet.isNotEmpty) ...[
                    const SizedBox(height: VesperMetrics.s1),
                    Text(
                      item.contextSnippet,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type.caption,
                    ),
                  ],
                  if (due != null || sayUndated) ...[
                    const SizedBox(height: VesperMetrics.s1),
                    Text(
                      dueSentence(due, item.dueGranularity, now: now),
                      style: type.caption.copyWith(
                        color: urgent ? VesperColors.accentText : VesperColors.textSecondary,
                      ),
                    ),
                  ],
                  GoalStepsPanel(item: item),
                  SourceCardPeek(cardId: item.sourceCardId, thumbnail: thumbnail),
                  const SizedBox(height: VesperMetrics.s1),
                  Wrap(
                    spacing: VesperMetrics.s2,
                    runSpacing: VesperMetrics.s2,
                    children: [
                      ActionControlButton(
                        label: '+1 day',
                        semanticLabel: 'Snooze one day: ${item.title}',
                        onPressed: () => controller.snooze(item, const Duration(days: 1)),
                      ),
                      ActionControlButton(
                        label: '+1 week',
                        semanticLabel: 'Snooze one week: ${item.title}',
                        onPressed: () => controller.snooze(item, const Duration(days: 7)),
                      ),
                      ActionControlButton(
                        label: 'Reschedule',
                        icon: VesperIcons.dueDate,
                        semanticLabel: 'Reschedule: ${item.title}',
                        onPressed: () => pickDateAndReschedule(context, ref, item),
                      ),
                      ActionControlButton(
                        label: 'Dismiss',
                        semanticLabel: 'Not a task: ${item.title}',
                        onPressed: () => controller.dismiss(item),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (!compact) return body;
    return _Swipe(
      id: item.id,
      onDone: () => controller.markDone(item),
      onSnooze: () => controller.snooze(item, const Duration(days: 1)),
      child: body,
    );
  }
}

/// Swipe right to complete, left to move one day later. The row always springs back: the
/// command removes or moves it through the shared state.
class _Swipe extends StatelessWidget {
  const _Swipe({
    required this.id,
    required this.onDone,
    required this.onSnooze,
    required this.child,
  });

  final String id;
  final VoidCallback onDone;
  final VoidCallback onSnooze;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    Widget side(IconData icon, String label, Alignment alignment) => Container(
      color: VesperColors.elevated,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: VesperMetrics.iconMedium, color: VesperColors.textPrimary),
          const SizedBox(width: VesperMetrics.s2),
          Text(label, style: type.label),
        ],
      ),
    );
    return Dismissible(
      key: ValueKey('swipe_$id'),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onDone();
        } else {
          onSnooze();
        }
        return false;
      },
      background: side(VesperIcons.done, 'Done', Alignment.centerLeft),
      secondaryBackground: side(VesperIcons.snooze, '+1 day', Alignment.centerRight),
      child: child,
    );
  }
}

/// A micro-step on the calendar: its ring, its words and the goal it belongs to. It can be
/// ticked off in one tap.
class StepRow extends ConsumerWidget {
  const StepRow({required this.entry, this.showDay = false, super.key});

  final CalendarEntry entry;

  /// Say which day the step is on (the to-do stream), not only the time (the day panel).
  final bool showDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final step = entry.step!;
    final item = entry.item;
    final local = entry.at.toLocal();
    final now = ref.watch(minuteNowProvider);
    final when = showDay ? dueWords(entry.at, DueGranularity.time, now: now) : clockTime(local);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompleteRing(
            label: 'Mark step done: ${step.title}',
            onPressed: () => ref
                .read(actionItemsControllerProvider.notifier)
                .send(
                  item,
                  CompleteMicroStep(
                    commandId: ActionCommandIds.next(),
                    itemId: item.id,
                    stepId: step.id,
                  ),
                ),
          ),
          const SizedBox(width: VesperMetrics.s1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: VesperMetrics.s2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step.title, style: type.bodyLarge.copyWith(fontSize: 15, height: 1.4)),
                  const SizedBox(height: VesperMetrics.s1),
                  Text(
                    when == 'overdue' ? 'Missed, for ${item.title}' : '$when for ${item.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.caption,
                  ),
                  SourceCardPeek(cardId: item.sourceCardId, thumbnail: false),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A done task in the "Done today" footer: struck through, with `Undo`.
class DoneRow extends ConsumerWidget {
  const DoneRow({required this.item, super.key});

  final ActionItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s1),
      child: Row(
        children: [
          const SizedBox(
            width: VesperMetrics.minTouchTarget - 8,
            child: Center(
              child: Icon(VesperIcons.done, size: 16, color: VesperColors.textSecondary),
            ),
          ),
          const SizedBox(width: VesperMetrics.s1),
          Expanded(
            child: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: struck(type.bodyLarge.copyWith(fontSize: 14)),
            ),
          ),
          const SizedBox(width: VesperMetrics.s2),
          ActionControlButton(
            label: 'Undo',
            icon: VesperIcons.undo,
            semanticLabel: 'Undo: ${item.title}',
            onPressed: () => ref.read(actionItemsControllerProvider.notifier).reopen(item),
          ),
        ],
      ),
    );
  }
}
