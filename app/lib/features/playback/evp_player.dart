import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../theme/pressable.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../stream/card_bodies.dart' show clockLabel;
import '../stream/card_text.dart';
import 'audio_player_service.dart';
import 'evp_painter.dart';
import 'peaks_providers.dart';
import 'segment_labels.dart';

/// A waveform you can tap: the point under the pointer becomes the time to play from.
///
/// The position maps to a time continuously (never snapped to a bar), so a tap lands within
/// half a pixel of audio of the pointer (spec 03, Requirement 7.2). It reads the width when
/// tapped instead of building through a `LayoutBuilder`, so it also works inside a card whose
/// row height is measured from its content.
class EvpWaveformView extends StatelessWidget {
  const EvpWaveformView({
    required this.peaks,
    required this.onSeek,
    this.progress = 0,
    this.fractures = const [],
    this.height = 48,
    this.semanticLabel = 'Voice waveform. Tap a moment to play from there.',
    super.key,
  });

  final List<double> peaks;
  final double progress;
  final List<double> fractures;
  final double height;
  final String semanticLabel;

  /// Called with the fraction `[0, 1]` of the clip that was tapped.
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    button: true,
    excludeSemantics: true,
    child: Builder(
      builder: (box) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final render = box.findRenderObject();
            if (render is! RenderBox || !render.hasSize) return;
            onSeek(EvpGeometry.fractionAt(details.localPosition.dx, render.size.width));
          },
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(
              painter: EvpPainter(peaks: peaks, progress: progress, fractures: fractures),
            ),
          ),
        ),
      ),
    ),
  );
}

/// One topic of a Brain Dump, as the master card shows it.
class BrainDumpSegment {
  const BrainDumpSegment({
    required this.cardId,
    required this.title,
    required this.startSec,
    required this.endSec,
  });

  final String cardId;
  final String title;
  final double startSec;
  final double endSec;
}

/// The topics of the Brain Dump [masterId], in the order they were said. Empty for any
/// other card.
final brainDumpSegmentsProvider = Provider.autoDispose.family<List<BrainDumpSegment>, String>((
  ref,
  masterId,
) {
  final cards = ref.watch(allCardsProvider).value ?? const <MemoryCard>[];
  return [
    for (final c in cards)
      if (c.brainDumpParentId == masterId && c.audioSlice != null)
        BrainDumpSegment(
          cardId: c.id,
          title: cardTitle(c),
          startSec: c.audioSlice!.startSec,
          endSec: c.audioSlice!.endSec,
        ),
  ]..sort((a, b) => a.startSec.compareTo(b.startSec));
});

/// The transcript line playing at [seconds] on the recording's timeline, or -1 before the
/// first line or when nothing plays. A pause between lines keeps the previous line lit
/// until the next one starts, so the highlight does not flicker.
int activeSegmentIndex(List<TranscriptSegment> segments, double? seconds) {
  if (seconds == null) return -1;
  var active = -1;
  for (var i = 0; i < segments.length; i++) {
    if (segments[i].startSec <= seconds) {
      active = i;
    } else {
      break;
    }
  }
  return active;
}

/// The player in the inspection view (spec 03, task 3): the waveform with its fracture
/// lines and segment labels, one Play control, the time, and the interactive transcript.
class EvpPlayer extends ConsumerWidget {
  const EvpPlayer({required this.card, super.key});

  final MemoryCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final state = ref.watch(audioPlayerProvider);
    final peaks = ref.watch(cardPeaksProvider(card.id));
    final segments = ref.watch(brainDumpSegmentsProvider(card.id));
    final playable = voiceInputOf(card) != null;
    final total = AudioPlayerService.playableSeconds(card);
    final playing = state.isPlaying(card.id);
    final isSlice = card.audioSlice != null;
    final service = ref.read(audioPlayerProvider.notifier);
    final failed = state.failedCardId == card.id;

    final fractures = [
      if (total != null && total > 0 && !isSlice)
        for (final s in segments)
          if (s.startSec > 0 && s.startSec < total) s.startSec / total,
    ];
    final seconds = state.secondsOf(card.id);
    final shown = state.isActive(card.id) ? state.position.inMilliseconds / 1000 : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EvpWaveformView(
          peaks: peaks,
          progress: state.progressOf(card.id),
          fractures: fractures,
          onSeek: playable ? (f) => service.seekFraction(card, f) : (_) {},
        ),
        if (segments.isNotEmpty && !isSlice && total != null && total > 0)
          SegmentLabelStrip(
            segments: segments,
            totalSec: total,
            activeSeconds: seconds,
            onTap: (segment) => service.playFrom(card, segment.startSec),
          ),
        const SizedBox(height: VesperMetrics.s3),
        Row(
          children: [
            QuietButton(
              label: playing ? 'Pause' : (isSlice ? 'Play this part' : 'Play'),
              icon: playing ? VesperIcons.pause : VesperIcons.play,
              onPressed: playable ? () => service.toggle(card) : null,
            ),
            const SizedBox(width: VesperMetrics.s3),
            if (total != null && total > 0)
              Text(
                shown == null ? clockLabel(total) : '${clockLabel(shown)} of ${clockLabel(total)}',
                style: type.caption,
              ),
          ],
        ),
        if (failed) ...[
          const SizedBox(height: VesperMetrics.s2),
          Text(
            'This recording could not be played here. The original can still be downloaded.',
            style: type.caption,
          ),
        ],
        if (card.transcriptSegments?.isNotEmpty ?? false) ...[
          const SizedBox(height: VesperMetrics.s4),
          TranscriptList(card: card),
        ],
      ],
    );
  }
}

/// Segment labels under a Brain Dump master's waveform, each at its segment's start, none
/// overlapping another. Tapping one plays the recording from that segment's exact start.
class SegmentLabelStrip extends StatelessWidget {
  const SegmentLabelStrip({
    required this.segments,
    required this.totalSec,
    required this.onTap,
    this.activeSeconds,
    super.key,
  });

  static const double rowHeight = 24;
  static const int rows = 2;

  final List<BrainDumpSegment> segments;
  final double totalSec;
  final double? activeSeconds;
  final ValueChanged<BrainDumpSegment> onTap;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final style = type.caption;
    return LayoutBuilder(
      builder: (context, constraints) {
        final track = EvpGeometry.usedWidth(EvpGeometry.barCountFor(constraints.maxWidth));
        double measure(String text) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: Directionality.of(context),
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        }

        final placed = placeSegmentLabels([
          for (final s in segments)
            SegmentLabelRequest(
              startFraction: s.startSec / totalSec,
              textWidth: measure(s.title) + VesperMetrics.s2,
            ),
        ], trackWidth: track);
        return SizedBox(
          height: rows * rowHeight,
          child: Stack(
            children: [
              for (final label in placed)
                Positioned(
                  left: label.left,
                  top: label.row * rowHeight,
                  width: label.width,
                  height: rowHeight,
                  child: _SegmentLabel(
                    segment: segments[label.index],
                    active: _isActive(segments[label.index]),
                    onTap: onTap,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  bool _isActive(BrainDumpSegment s) {
    final at = activeSeconds;
    return at != null && at >= s.startSec && at < s.endSec;
  }
}

class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel({required this.segment, required this.active, required this.onTap});

  final BrainDumpSegment segment;
  final bool active;
  final ValueChanged<BrainDumpSegment> onTap;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Pressable(
      onTap: () => onTap(segment),
      semanticLabel: 'Play ${segment.title} from ${clockLabel(segment.startSec)}',
      builder: (context, state) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: VesperMetrics.s1),
          child: Text(
            segment.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.caption.copyWith(
              color: active || state.hovered
                  ? VesperColors.textPrimary
                  : VesperColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// The transcript as lines you can tap to jump to, with the line being played lit by a
/// short terracotta rule (spec 03, Requirement 7.4).
class TranscriptList extends ConsumerWidget {
  const TranscriptList({required this.card, super.key});

  final MemoryCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final segments = card.transcriptSegments ?? const <TranscriptSegment>[];
    if (segments.isEmpty) return const SizedBox.shrink();
    final seconds = ref.watch(audioPlayerProvider.select((s) => s.secondsOf(card.id)));
    final active = activeSegmentIndex(segments, seconds);
    final playable = voiceInputOf(card) != null;
    final type = VesperTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, segment) in segments.indexed)
          Pressable(
            onTap: playable
                ? () => ref.read(audioPlayerProvider.notifier).playFrom(card, segment.startSec)
                : null,
            semanticLabel: 'Play from ${clockLabel(segment.startSec)}: ${segment.text}',
            builder: (context, state) => Padding(
              key: ValueKey('transcript_$i'),
              padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The line being played gets a 2 dp terracotta rule (an active indicator).
                  Container(
                    width: VesperMetrics.navIndicatorWidth,
                    height: 20,
                    color: i == active ? VesperColors.accent : Colors.transparent,
                  ),
                  const SizedBox(width: VesperMetrics.s3),
                  SizedBox(
                    width: 44,
                    child: Text(clockLabel(segment.startSec), style: type.caption),
                  ),
                  Expanded(
                    child: Text(
                      segment.text,
                      style: type.bodyLarge.copyWith(
                        fontSize: 15,
                        color: i == active || state.hovered
                            ? VesperColors.textPrimary
                            : VesperColors.textStrong,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
