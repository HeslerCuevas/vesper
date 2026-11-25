import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/digest_providers.dart';
import '../../app/providers.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../playback/playback_controller.dart';
import 'card_text.dart';
import 'quiet_timestamp.dart';
import 'stream_providers.dart';
import 'structured_table_view.dart';
import 'waveform_bars.dart';

/// A memory read in full: quiet timestamp, serif title, the whole text, an optional
/// Edit and, at the bottom, the Pin row. Shared by the 340 dp drawer, the tablet bottom
/// sheet and the phone full-screen route.
///
/// Pin replaces "archive": nothing is ever archived away (GR-03), pinning keeps a
/// memory crisp and the mist does the rest.
class MemoryDetail extends ConsumerStatefulWidget {
  const MemoryDetail({
    required this.cardId,
    this.padding = const EdgeInsets.all(VesperMetrics.drawerPadding),
    super.key,
  });

  final String cardId;
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<MemoryDetail> createState() => _MemoryDetailState();
}

class _MemoryDetailState extends ConsumerState<MemoryDetail> {
  final _title = TextEditingController();
  bool _editing = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MemoryDetail old) {
    super.didUpdateWidget(old);
    if (old.cardId != widget.cardId) _editing = false;
  }

  void _startEdit(MemoryCard card) {
    _title.text = cardTitle(card);
    setState(() => _editing = true);
  }

  Future<void> _save(MemoryCard card) async {
    final text = _title.text.trim();
    setState(() => _editing = false);
    // An empty title is "no edit": the digested or derived title stays.
    if (text.isEmpty || text == cardTitle(card)) return;
    final edited = card.userEdited ?? const UserEdited();
    await ref
        .read(cardRepositoryProvider)
        .upsert(card.copyWith(headline: text, userEdited: edited.copyWith(headline: true)));
  }

  @override
  Widget build(BuildContext context) {
    final card = ref.watch(cardProvider(widget.cardId)).value;
    if (card == null) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final now = ref.watch(nowProvider);
    final stamp = stampSentence(card.contextStamp);
    final body = cardBody(card);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: widget.padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(quietTimestamp(card.createdAt, now: now), style: type.caption),
                if (stamp != null) Text(stamp, style: type.caption),
                const SizedBox(height: VesperMetrics.s3),
                if (_editing)
                  TextField(
                    controller: _title,
                    autofocus: true,
                    style: type.drawerTitle,
                    cursorColor: VesperColors.accent,
                    maxLines: null,
                    onSubmitted: (_) => _save(card),
                  )
                else
                  Text(cardTitle(card), style: type.drawerTitle),
                const SizedBox(height: VesperMetrics.s5),
                const Divider(),
                const SizedBox(height: VesperMetrics.s5),
                if (isVoiceCard(card)) ...[
                  _VoiceRow(card: card),
                  const SizedBox(height: VesperMetrics.s5),
                ],
                if (brainDumpSentence(card) case final slice?) ...[
                  Text(slice, style: type.caption),
                  const SizedBox(height: VesperMetrics.s3),
                ],
                if (comboSentence(card) case final combo?) ...[
                  Text(combo, style: type.caption),
                  const SizedBox(height: VesperMetrics.s3),
                ],
                if (card.structuredTable case final table?) ...[
                  StructuredTableView(table: table),
                  const SizedBox(height: VesperMetrics.s5),
                ],
                if (failedStepsSentence(card) case final unfinished?) ...[
                  Text(unfinished, style: type.caption),
                  const SizedBox(height: VesperMetrics.s2),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: QuietButton(
                      label: 'Try again',
                      icon: VesperIcons.retry,
                      onPressed: () => ref.read(outboxWorkerProvider).retryFailed(card.id),
                    ),
                  ),
                  const SizedBox(height: VesperMetrics.s3),
                ],
                for (final paragraph in body) ...[
                  Text(paragraph, style: type.bodyLarge),
                  const SizedBox(height: VesperMetrics.s3),
                ],
                const SizedBox(height: VesperMetrics.s2),
                Text(ageCaption(card.createdAt, now: now), style: type.caption),
                const SizedBox(height: VesperMetrics.s5),
                Wrap(
                  spacing: VesperMetrics.s2,
                  runSpacing: VesperMetrics.s2,
                  children: _editing
                      ? [
                          QuietButton(label: 'Save', onPressed: () => _save(card)),
                          QuietButton(
                            label: 'Cancel',
                            onPressed: () => setState(() => _editing = false),
                          ),
                        ]
                      : [
                          QuietButton(
                            label: 'Edit',
                            icon: VesperIcons.edit,
                            onPressed: () => _startEdit(card),
                          ),
                        ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.padding.horizontal / 2),
          child: const Divider(),
        ),
        _PinRow(card: card, padding: widget.padding),
      ],
    );
  }
}

/// The voice note: its waveform and one Play control. A Brain Dump child plays only its
/// slice of the master recording (Requirement 5.4).
class _VoiceRow extends ConsumerWidget {
  const _VoiceRow({required this.card});

  final MemoryCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(playbackControllerProvider);
    final playing = playback.isPlaying(card.id);
    final isSlice = card.audioSlice != null;
    final playable = voiceInputOf(card) != null;
    return Row(
      children: [
        Flexible(
          child: Align(
            alignment: Alignment.centerLeft,
            child: WaveformBars(
              heights: waveformHeights(card.id, count: 26),
              progress: playing ? playback.progress : 0,
            ),
          ),
        ),
        const SizedBox(width: VesperMetrics.s3),
        QuietButton(
          label: playing ? 'Stop' : (isSlice ? 'Play this part' : 'Play'),
          icon: playing ? VesperIcons.pause : VesperIcons.play,
          onPressed: playable
              ? () => ref.read(playbackControllerProvider.notifier).toggle(card)
              : null,
        ),
      ],
    );
  }
}

class _PinRow extends ConsumerWidget {
  const _PinRow({required this.card, required this.padding});

  final MemoryCard card;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final resolved = padding.resolve(Directionality.of(context));
    return Padding(
      padding: EdgeInsets.fromLTRB(
        resolved.left,
        VesperMetrics.s3,
        resolved.right,
        VesperMetrics.s3,
      ),
      child: Row(
        children: [
          Expanded(child: Text('Keep this close to the surface', style: type.body)),
          Semantics(
            label: 'Pin this memory',
            child: Switch(
              value: card.isPinned,
              onChanged: (value) =>
                  ref.read(cardRepositoryProvider).setPinned(card.id, pinned: value),
            ),
          ),
        ],
      ),
    );
  }
}
