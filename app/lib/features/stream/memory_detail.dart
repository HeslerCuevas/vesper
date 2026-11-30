import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../compile/selection_controller.dart';
import '../expiry/expiry_controls.dart';
import '../inspection/connection_slots.dart';
import '../inspection/derived_section.dart';
import '../inspection/inspection_widgets.dart';
import '../inspection/raw_section.dart';
import '../playback/evp_player.dart';
import '../triage/triage_actions.dart';
import 'card_text.dart';
import 'quiet_timestamp.dart';
import 'stream_providers.dart';

/// A memory read in full (spec 03, task 2): the quiet timestamp, the serif title, then what
/// the user kept ("As you kept it"), how Vesper read it ("As Vesper read it") and the parts
/// spec 04 fills in, with the Pin row fixed at the bottom. Shared by the right-hand pane,
/// the tablet sheet and the phone route.
///
/// Editing is optional and never required (spec 03, 2.3). Tapping the title, or Edit, makes
/// the headline and tags editable. Saving marks what changed `userEdited`, so a later
/// re-digestion keeps it.
///
/// Pin replaces "archive": nothing is ever archived away (GR-03), pinning keeps a memory
/// crisp and the mist does the rest.
class MemoryDetail extends ConsumerStatefulWidget {
  const MemoryDetail({
    required this.cardId,
    this.padding = const EdgeInsets.all(VesperMetrics.drawerPadding),
    this.scrollController,
    this.showGrabber = false,
    super.key,
  });

  final String cardId;
  final EdgeInsetsGeometry padding;

  /// The sheet's controller, so dragging the content drags the sheet.
  final ScrollController? scrollController;

  /// A small handle at the top, for the draggable tablet sheet.
  final bool showGrabber;

  @override
  ConsumerState<MemoryDetail> createState() => _MemoryDetailState();
}

class _MemoryDetailState extends ConsumerState<MemoryDetail> {
  final _title = TextEditingController();
  bool _editing = false;
  List<String> _tags = const [];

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
    if (_editing) return;
    _title.text = cardTitle(card);
    setState(() {
      _editing = true;
      _tags = card.topicTags;
    });
  }

  Future<void> _save(MemoryCard card) async {
    final text = _title.text.trim();
    final tags = _tags;
    setState(() => _editing = false);
    // An empty title is "no edit": the digested or derived title stays.
    final headlineChanged = text.isNotEmpty && text != cardTitle(card);
    final tagsChanged = !listEquals(tags, card.topicTags);
    if (!headlineChanged && !tagsChanged) return;
    final edited = card.userEdited ?? const UserEdited();
    // Derived fields only: the raw inputs are never rewritten by an edit (GR-04).
    await ref
        .read(cardRepositoryProvider)
        .writeDerived(
          card.copyWith(
            headline: headlineChanged ? text : card.headline,
            topicTags: tagsChanged ? tags : card.topicTags,
            userEdited: edited.copyWith(
              headline: edited.headline || headlineChanged,
              tags: edited.tags || tagsChanged,
            ),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final card = ref.watch(cardProvider(widget.cardId)).value;
    if (card == null) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final now = ref.watch(nowProvider);
    final stamp = stampSentence(card.contextStamp);
    final derivedShown = DerivedSection.hasContent(card) || _editing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SelectionArea(
            child: SingleChildScrollView(
              controller: widget.scrollController,
              padding: widget.padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.showGrabber)
                    Center(
                      child: Container(
                        width: 36,
                        height: 3,
                        margin: const EdgeInsets.only(bottom: VesperMetrics.s4),
                        decoration: BoxDecoration(
                          color: VesperColors.mist.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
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
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _startEdit(card),
                      child: Text(cardTitle(card), style: type.drawerTitle),
                    ),
                  const SizedBox(height: VesperMetrics.s3),
                  Wrap(
                    spacing: VesperMetrics.s2,
                    runSpacing: VesperMetrics.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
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
                            QuietButton(
                              label: card.isPinned ? 'Unpin' : 'Pin',
                              icon: card.isPinned ? VesperIcons.unpin : VesperIcons.pin,
                              onPressed: () => ref.read(cardTriageProvider).togglePin(card.id),
                            ),
                            // When it dissolves, and the presets 2h, 24h, 7d and Never.
                            ExpiryControl(cardId: card.id),
                            // This memory and the ones its threads join it to, picked for Compile.
                            QuietButton(
                              label: 'Select thread',
                              icon: VesperIcons.selectThread,
                              onPressed: () => unawaited(
                                ref.read(selectionProvider.notifier).selectThread(card.id),
                              ),
                            ),
                          ],
                  ),
                  const SizedBox(height: VesperMetrics.s5),
                  const Divider(),
                  const SizedBox(height: VesperMetrics.s5),
                  if (brainDumpSentence(card) case final slice?) ...[
                    Text(slice, style: type.caption),
                    const SizedBox(height: VesperMetrics.s3),
                  ],
                  if (comboSentence(card) case final combo?) ...[
                    Text(combo, style: type.caption),
                    const SizedBox(height: VesperMetrics.s3),
                  ],
                  ActionItemsSection(cardId: card.id),
                  const InspectionHeading('As you kept it'),
                  RawSection(
                    card: card,
                    voice: isVoiceCard(card) ? EvpPlayer(card: card) : null,
                  ),
                  const InspectionHeading('As Vesper read it'),
                  if (derivedShown)
                    DerivedSection(
                      card: card,
                      editing: _editing,
                      tags: _editing ? _tags : card.topicTags,
                      onTagsChanged: (tags) => setState(() => _tags = tags),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: VesperMetrics.s4),
                      child: Text(
                        isDivining(card)
                            ? 'Vesper is still reading this.'
                            : 'Nothing was added to this memory.',
                        style: type.body,
                      ),
                    ),
                  ConnectedMemoriesSlot(cardId: card.id),
                  ContradictionsSlot(cardId: card.id),
                  DossiersSlot(cardId: card.id),
                  const SizedBox(height: VesperMetrics.s2),
                  Text(ageCaption(card.createdAt, now: now), style: type.caption),
                ],
              ),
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
