import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../app/digest_providers.dart' show dossierServiceProvider;
import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../data/db/vesper_database.dart' show ActionItemRow;
import '../../fx/portrait_silhouette.dart';
import '../../fx/wax_seal.dart';
import '../../theme/pressable.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_motion.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_providers.dart';
import '../grimoire/task_row.dart' show CompleteRing;
import '../inspection/inspection_actions.dart';
import '../inspection/inspection_widgets.dart';
import '../stream/card_text.dart';
import '../stream/index_card.dart';
import '../stream/quiet_timestamp.dart';
import '../stream/stream_chrome.dart';
import 'dossier_card.dart';
import 'dossier_providers.dart';

/// Opens memory [id] from a screen that is not the stream. On a wide layout the memory opens in
/// the stream's pane, so the stream comes first.
void openMemoryFrom(BuildContext context, WidgetRef ref, String id) {
  if (Breakpoint.of(context).hasSidebar) context.go(VesperSections.stream.path);
  ref.read(inspectionActionsProvider).open(context, id);
}

/// One person (spec 04, task 8.2, Requirement 12.2): their traits and preferences, what they
/// shared, the open items that involve them, and every memory that mentions them in order.
/// Rename and Merge (task 8.3) are here too, and neither is ever required.
class DossierDetailScreen extends ConsumerStatefulWidget {
  const DossierDetailScreen({required this.dossierId, super.key});

  final String dossierId;

  @override
  ConsumerState<DossierDetailScreen> createState() => _DossierDetailScreenState();
}

enum _Panel { none, rename, merge }

class _DossierDetailScreenState extends ConsumerState<DossierDetailScreen> {
  final _name = TextEditingController();
  _Panel _panel = _Panel.none;
  String? _mergeWith;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _saveName(PersonDossier d) async {
    final text = _name.text.trim();
    setState(() => _panel = _Panel.none);
    if (text.isEmpty || text == d.name) return;
    await ref.read(dossierServiceProvider).rename(d.id, text);
  }

  Future<void> _merge(PersonDossier keep) async {
    final other = _mergeWith;
    setState(() {
      _panel = _Panel.none;
      _mergeWith = null;
    });
    if (other != null) await ref.read(dossierServiceProvider).merge(keep.id, other);
  }

  @override
  Widget build(BuildContext context) {
    final entry = ref.watch(dossierEntryProvider(widget.dossierId));
    final type = VesperTypography.of(context);
    final compact = Breakpoint.of(context).isCompact;
    final pad = compact ? VesperMetrics.s4 : VesperMetrics.s10;
    // Under the floating bottom bar on a phone, so the last card and its player stay visible.
    final bottomClearance = compact
        ? MediaQuery.paddingOf(context).bottom + kBottomNavigationBarHeight + 32
        : VesperMetrics.s10;

    Widget back() => Padding(
      padding: const EdgeInsets.fromLTRB(VesperMetrics.s2, VesperMetrics.s2, 0, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: QuietIconButton(
          icon: VesperIcons.back,
          label: 'Back to People',
          onTap: () => context.go(VesperSections.dossiers.path),
        ),
      ),
    );

    if (entry == null) {
      return SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            back(),
            Padding(
              padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s8, pad, 0),
              child: Text('This person is not in your memories any more.', style: type.body),
            ),
          ],
        ),
      );
    }

    final d = entry.dossier;
    final now = ref.watch(nowProvider);
    final others = [
      for (final e in ref.watch(dossierEntriesProvider))
        if (e.dossier.id != d.id) e.dossier,
    ];
    final cards = {for (final c in entry.mentions) c.id: c};
    final recommendations = ref.watch(dossierRecommendationsProvider(d.id));
    final openItems = ref.watch(dossierOpenItemsProvider(d.id)).value ?? const [];
    // The tasks as they are shown now (a tap shows at once), to tick them and to tell a finished
    // one from one that left the list for another reason.
    final shownItems = {for (final i in ref.watch(shownActionItemsProvider)) i.id: i};
    final finished = {
      for (final i in shownItems.values)
        if (i.status == ActionStatus.completed) i.id,
    };

    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [InspectionHeading(title), ...children],
      ),
    );

    Widget source(String cardId) {
      final card = cards[cardId];
      if (card == null) return const SizedBox.shrink();
      return Pressable(
        onTap: () => openMemoryFrom(context, ref, cardId),
        semanticLabel: 'Open the memory: ${cardTitle(card)}',
        builder: (context, state) => Text(
          'From ${cardTitle(card)}',
          style: type.caption.copyWith(
            color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
          ),
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          back(),
          Expanded(
            child: SingleChildScrollView(
              primary: true,
              // On a phone the last memory scrolls clear of the floating bottom bar.
              padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s4, pad, bottomClearance),
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  // Full width up to 720, so every memory card below is exactly as wide as the rest.
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                PortraitSilhouette(seed: d.id, size: 72),
                                Positioned(
                                  right: -10,
                                  bottom: -10,
                                  child: WaxSeal(
                                    initial: WaxSeal.initialOf(d.name),
                                    seed: d.id,
                                    size: 32,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: VesperMetrics.s5),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(d.name, style: type.drawerTitle),
                                  ),
                                  const SizedBox(height: VesperMetrics.s1),
                                  Text(
                                    'Mentioned in ${memoryCount(entry.mentions.length)}. '
                                    'Last mentioned ${quietTimestamp(entry.lastMention, now: now)}.',
                                    style: type.caption,
                                  ),
                                  if (d.aliases.isNotEmpty)
                                    Text(
                                      'Also written as ${d.aliases.join(', ')}.',
                                      style: type.caption,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: VesperMetrics.s4),
                        Wrap(
                          spacing: VesperMetrics.s2,
                          runSpacing: VesperMetrics.s2,
                          children: [
                            QuietButton(
                              label: 'Rename',
                              icon: VesperIcons.renamePerson,
                              onPressed: () => setState(() {
                                _name.text = d.name;
                                _panel = _panel == _Panel.rename ? _Panel.none : _Panel.rename;
                              }),
                            ),
                            if (others.isNotEmpty)
                              QuietButton(
                                label: 'Merge',
                                icon: VesperIcons.mergePeople,
                                onPressed: () => setState(() {
                                  _mergeWith = null;
                                  _panel = _panel == _Panel.merge ? _Panel.none : _Panel.merge;
                                }),
                              ),
                          ],
                        ),
                        if (_panel == _Panel.rename) ...[
                          const SizedBox(height: VesperMetrics.s3),
                          _RenamePanel(
                            controller: _name,
                            onSave: () => _saveName(d),
                            onCancel: () => setState(() => _panel = _Panel.none),
                          ),
                        ],
                        if (_panel == _Panel.merge) ...[
                          const SizedBox(height: VesperMetrics.s3),
                          _MergePanel(
                            keep: d,
                            candidates: others,
                            chosen: _mergeWith,
                            onChoose: (id) => setState(() => _mergeWith = id),
                            onConfirm: () => _merge(d),
                            onCancel: () => setState(() {
                              _panel = _Panel.none;
                              _mergeWith = null;
                            }),
                          ),
                        ],
                        const SizedBox(height: VesperMetrics.s6),
                        section('Traits and preferences', [
                          if (d.aggregatedTraits.isEmpty)
                            Text('Nothing has been noted about them yet.', style: type.body)
                          else
                            for (final t in d.aggregatedTraits)
                              Padding(
                                padding: const EdgeInsets.only(bottom: VesperMetrics.s3),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t.text, style: type.body),
                                    source(t.sourceCardId),
                                  ],
                                ),
                              ),
                        ]),
                        section('Shared recommendations', [
                          if (recommendations.isEmpty)
                            Text('They have not recommended anything yet.', style: type.body)
                          else
                            for (final r in recommendations)
                              Padding(
                                padding: const EdgeInsets.only(bottom: VesperMetrics.s2),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 3,
                                        right: VesperMetrics.s2,
                                      ),
                                      child: Icon(
                                        switch (r.type) {
                                          EntityType.book => VesperIcons.recommendBook,
                                          EntityType.tool => VesperIcons.recommendTool,
                                          EntityType.place => VesperIcons.recommendPlace,
                                          _ => VesperIcons.recommendOrganization,
                                        },
                                        size: VesperMetrics.iconSmall,
                                        color: VesperColors.textSecondary,
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(r.name, style: type.body),
                                          source(r.cardId),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ]),
                        section('Open items', [
                          if (openItems.isEmpty)
                            Text('Nothing open involves them.', style: type.body),
                          // A task ticked here draws its tick and strike in place, then folds away.
                          ChoreographedColumn<ActionItemRow>(
                            items: openItems,
                            idOf: (a) => a.id,
                            completedIds: finished,
                            itemBuilder: (context, a, done) => Padding(
                              padding: const EdgeInsets.only(bottom: VesperMetrics.s2),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CompleteRing(
                                    label: 'Mark done: ${a.title}',
                                    done: done,
                                    onPressed: shownItems[a.id] == null
                                        ? null
                                        : () => ref
                                              .read(actionItemsControllerProvider.notifier)
                                              .markDone(shownItems[a.id]!),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: VesperMetrics.s2),
                                      child: Pressable(
                                        onTap: () => openMemoryFrom(context, ref, a.sourceCardId),
                                        semanticLabel: 'Open item: ${a.title}',
                                        builder: (context, state) => Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            StrikeText(
                                              a.title,
                                              style: type.body.copyWith(
                                                color: state.hovered
                                                    ? VesperColors.textPrimary
                                                    : type.body.color,
                                              ),
                                              struck: done,
                                            ),
                                            if (a.dueDate != null)
                                              Text(
                                                quietTimestamp(a.dueDate!, now: now),
                                                style: type.caption,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ]),
                        InspectionHeading(
                          'Every memory that mentions them (${entry.mentions.length})',
                        ),
                        // The memories: one column, every card the same width whatever its text.
                        Column(
                          key: const ValueKey('dossier_memories'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final c in entry.mentions)
                              Padding(
                                padding: const EdgeInsets.only(bottom: VesperMetrics.s4),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: IndexCard(
                                    key: ValueKey('feed_${c.id}'),
                                    cardId: c.id,
                                    onTap: () => openMemoryFrom(context, ref, c.id),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RenamePanel extends StatelessWidget {
  const _RenamePanel({required this.controller, required this.onSave, required this.onCancel});

  final TextEditingController controller;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: VesperMetrics.searchHeight,
            child: TextField(
              controller: controller,
              autofocus: true,
              style: type.label.copyWith(fontWeight: FontWeight.w400),
              cursorColor: VesperColors.accent,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSave(),
              decoration: const InputDecoration(hintText: 'Their name'),
            ),
          ),
        ),
        const SizedBox(width: VesperMetrics.s2),
        QuietButton(label: 'Save', onPressed: onSave),
        const SizedBox(width: VesperMetrics.s2),
        QuietButton(label: 'Cancel', onPressed: onCancel),
      ],
    );
  }
}

class _MergePanel extends StatelessWidget {
  const _MergePanel({
    required this.keep,
    required this.candidates,
    required this.chosen,
    required this.onChoose,
    required this.onConfirm,
    required this.onCancel,
  });

  final PersonDossier keep;
  final List<PersonDossier> candidates;
  final String? chosen;
  final ValueChanged<String> onChoose;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final picked = candidates.where((c) => c.id == chosen).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Who is the same person as ${keep.name}?', style: type.body),
        const SizedBox(height: VesperMetrics.s2),
        Wrap(
          spacing: VesperMetrics.s2,
          runSpacing: VesperMetrics.s2,
          children: [
            for (final c in candidates)
              Pressable(
                onTap: () => onChoose(c.id),
                selected: c.id == chosen,
                semanticLabel: 'Same person: ${c.name}',
                builder: (context, state) => DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.id == chosen || state.hovered
                        ? VesperColors.elevated
                        : VesperColors.canvas,
                    borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
                    border: Border.all(color: VesperColors.hairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s3, vertical: 6),
                    child: Text(
                      c.name,
                      style: type.label.copyWith(
                        fontSize: 13,
                        color: c.id == chosen
                            ? VesperColors.textPrimary
                            : VesperColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (picked != null) ...[
          const SizedBox(height: VesperMetrics.s3),
          Text(
            'Merging keeps one person named ${keep.name} with everything from ${picked.name}. '
            'No memory is changed.',
            style: type.caption,
          ),
          const SizedBox(height: VesperMetrics.s2),
          Row(
            children: [
              QuietButton(label: 'Merge ${picked.name} into ${keep.name}', onPressed: onConfirm),
              const SizedBox(width: VesperMetrics.s2),
              QuietButton(label: 'Cancel', onPressed: onCancel),
            ],
          ),
        ],
      ],
    );
  }
}
