import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../features/inspection/inspection_actions.dart';
import '../features/search/instant_search.dart';
import '../features/search/search_controller.dart';
import '../features/stream/card_text.dart';
import '../features/stream/quiet_timestamp.dart';
import '../theme/pressable.dart';
import '../theme/vesper_colors.dart';
import '../theme/vesper_icons.dart';
import '../theme/vesper_metrics.dart';
import '../theme/vesper_typography.dart';
import 'providers.dart';
import 'sections.dart';

/// One command of the Summon palette.
@immutable
class SummonCommand {
  const SummonCommand({
    required this.label,
    required this.icon,
    required this.hint,
    required this.run,
    this.onlyWhenTyping = false,
  });

  final String label;
  final IconData icon;

  /// Plain-language shortcut hint, for example "G then S".
  final String hint;
  final VoidCallback run;

  /// Listed only once something is typed and it matches (the vibe and color toggles).
  final bool onlyWhenTyping;
}

/// The `Ctrl/Cmd + K` palette (spec 04, task 2.5): type to find memories, or to run a
/// command: jump to a section, toggle a vibe or color filter, start a quick capture.
///
/// Memories come from the same full-text and structured search as the stream, without the
/// network, so the palette answers as fast as it opens.
class SummonPalette extends ConsumerStatefulWidget {
  const SummonPalette({required this.commands, this.onSearch, super.key});

  final List<SummonCommand> commands;

  /// "Search for ..." hands the text to the main search. Without it that row is not offered.
  final void Function(String query)? onSearch;

  static Future<void> show(
    BuildContext context,
    List<SummonCommand> commands, {
    void Function(String query)? onSearch,
  }) => showDialog<void>(
    context: context,
    barrierColor: VesperColors.scrim,
    builder: (_) => SummonPalette(commands: commands, onSearch: onSearch),
  );

  /// The default commands: jump to a section, start a quick capture and, when the callbacks
  /// are given, toggle vibe and color filters or clear them.
  static List<SummonCommand> defaultCommands({
    required void Function(String path) goTo,
    required VoidCallback quickCapture,
    void Function(Vibe vibe)? toggleVibe,
    void Function(String color)? toggleColor,
    VoidCallback? clearFilters,
  }) => [
    for (final section in VesperSections.all)
      SummonCommand(
        label: section == VesperSections.settings ? 'Open Settings' : 'Go to ${section.label}',
        icon: section.icon,
        hint: section == VesperSections.settings ? 'G then comma' : 'G then ${section.chordLabel}',
        run: () => goTo(section.path),
      ),
    SummonCommand(label: 'Quick capture', icon: VesperIcons.capture, hint: 'N', run: quickCapture),
    if (clearFilters != null)
      SummonCommand(
        label: 'Clear search filters',
        icon: VesperIcons.removeFilter,
        hint: '',
        run: clearFilters,
        onlyWhenTyping: true,
      ),
    if (toggleVibe != null)
      for (final vibe in Vibe.values)
        SummonCommand(
          label: 'Toggle vibe: ${QueryPlan.moodLabel(vibe)}',
          icon: VesperIcons.filterMood,
          hint: 'Filter',
          run: () => toggleVibe(vibe),
          onlyWhenTyping: true,
        ),
    if (toggleColor != null)
      for (final name in colorSwatchNames)
        SummonCommand(
          label: 'Toggle color: $name',
          icon: VesperIcons.filterColor,
          hint: 'Filter',
          run: () => toggleColor(name),
          onlyWhenTyping: true,
        ),
  ];

  @override
  ConsumerState<SummonPalette> createState() => _SummonPaletteState();
}

/// A row of the palette: a heading, a memory, a command or the "search for" row.
sealed class _Entry {
  const _Entry();
}

class _Heading extends _Entry {
  const _Heading(this.text);

  final String text;
}

class _MemoryEntry extends _Entry {
  const _MemoryEntry(this.card);

  final MemoryCard card;
}

class _CommandEntry extends _Entry {
  const _CommandEntry(this.command);

  final SummonCommand command;
}

class _SearchEntry extends _Entry {
  const _SearchEntry(this.query);

  final String query;
}

class _SummonPaletteState extends ConsumerState<SummonPalette> {
  static const _debounce = Duration(milliseconds: 80);
  static const _memoryLimit = 6;

  final _controller = TextEditingController();
  Timer? _timer;
  int _generation = 0;
  String _query = '';
  int _highlight = 0;
  List<MemoryCard> _memories = const [];

  @override
  void dispose() {
    _timer?.cancel();
    _generation++;
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _query = value;
      _highlight = 0;
    });
    _timer?.cancel();
    final generation = ++_generation;
    if (value.trim().isEmpty) {
      setState(() => _memories = const []);
      return;
    }
    _timer = Timer(_debounce, () => unawaited(_findMemories(value, generation)));
  }

  Future<void> _findMemories(String text, int generation) async {
    final cards = ref.read(allCardsProvider).value ?? const <MemoryCard>[];
    final now = clock.now();
    final plan = QueryParser(vocabulary: ref.read(queryVocabularyProvider))
        .parse(text, now: now, utcOffset: now.timeZoneOffset);
    if (plan.isEmpty) return;
    final instant = await InstantSearch.run(
      lexicalSearch: ref.read(lexicalSearchProvider),
      plan: plan,
      cards: cards,
      limit: 12,
    );
    if (!mounted || generation != _generation) return;
    final byId = {for (final c in cards) c.id: c};
    setState(() {
      _memories = [for (final r in instant.fuse(byId).take(_memoryLimit)) byId[r.id]!];
    });
  }

  List<SummonCommand> get _matchingCommands {
    final q = _query.trim().toLowerCase();
    return [
      for (final c in widget.commands)
        if (q.isEmpty ? !c.onlyWhenTyping : c.label.toLowerCase().contains(q)) c,
    ];
  }

  List<_Entry> get _entries {
    final q = _query.trim();
    final commands = _matchingCommands;
    return [
      if (q.isNotEmpty && widget.onSearch != null) _SearchEntry(q),
      if (_memories.isNotEmpty) ...[
        const _Heading('Memories'),
        for (final m in _memories) _MemoryEntry(m),
      ],
      if (commands.isNotEmpty) ...[
        if (_memories.isNotEmpty || q.isNotEmpty) const _Heading('Commands'),
        for (final c in commands) _CommandEntry(c),
      ],
    ];
  }

  void _run(_Entry entry) {
    Navigator.of(context).pop();
    switch (entry) {
      case _CommandEntry(:final command):
        command.run();
      case _MemoryEntry(:final card):
        ref.read(inspectionActionsProvider).openById(card.id);
      case _SearchEntry(:final query):
        widget.onSearch?.call(query);
      case _Heading():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final entries = _entries;
    // The rows that can be highlighted and run (headings are skipped).
    final runnable = [
      for (final e in entries)
        if (e is! _Heading) e,
    ];
    if (_highlight >= runnable.length) _highlight = runnable.isEmpty ? 0 : runnable.length - 1;
    final empty = _query.trim().isNotEmpty && runnable.isEmpty;
    return Dialog(
      backgroundColor: VesperColors.elevated,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: VesperMetrics.s4,
        vertical: VesperMetrics.s12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
        side: const BorderSide(color: VesperColors.hairline),
      ),
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => setState(
              () => _highlight = runnable.isEmpty ? 0 : (_highlight + 1) % runnable.length,
            ),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => setState(
              () => _highlight = runnable.isEmpty
                  ? 0
                  : (_highlight - 1 + runnable.length) % runnable.length,
            ),
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(VesperMetrics.s3),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  style: type.body.copyWith(color: VesperColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Search memories, jump to a section or start a capture',
                    prefixIcon: Icon(VesperIcons.search, size: VesperMetrics.iconSmall),
                  ),
                  onChanged: _onChanged,
                  onSubmitted: (_) {
                    if (runnable.isNotEmpty) _run(runnable[_highlight]);
                  },
                ),
              ),
              const Divider(),
              Flexible(
                child: empty
                    ? Padding(
                        padding: const EdgeInsets.all(VesperMetrics.s5),
                        child: Text('Nothing matches that yet.', style: type.body),
                      )
                    : ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(VesperMetrics.s2),
                        children: [
                          for (final entry in entries)
                            switch (entry) {
                              _Heading(:final text) => Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  VesperMetrics.s3,
                                  VesperMetrics.s3,
                                  VesperMetrics.s3,
                                  VesperMetrics.s1,
                                ),
                                child: Text(text, style: type.caption),
                              ),
                              _ => _PaletteRow(
                                entry: entry,
                                highlighted: identical(entry, runnable.elementAtOrNull(_highlight)),
                                onTap: () => _run(entry),
                              ),
                            },
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends ConsumerWidget {
  const _PaletteRow({required this.entry, required this.highlighted, required this.onTap});

  final _Entry entry;
  final bool highlighted;
  final VoidCallback onTap;

  static IconData _memoryIcon(MemoryCard card) {
    if (card.modalities.contains(Modality.audio)) return VesperIcons.filterVoice;
    if (card.modalities.contains(Modality.image)) return VesperIcons.filterImage;
    if (card.modalities.contains(Modality.url)) return VesperIcons.filterLink;
    return VesperIcons.filterNote;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final (icon, label, hint) = switch (entry) {
      _CommandEntry(:final command) => (command.icon, command.label, command.hint),
      _MemoryEntry(:final card) => (
        _memoryIcon(card),
        cardTitle(card),
        quietTimestamp(card.createdAt, now: ref.watch(nowProvider)),
      ),
      _SearchEntry(:final query) => (VesperIcons.search, 'Search for "$query"', 'Enter'),
      _Heading() => (VesperIcons.search, '', ''),
    };
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, state) => Material(
        color: highlighted || state.hovered ? VesperColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: VesperMetrics.s3,
            vertical: VesperMetrics.s3,
          ),
          child: Row(
            children: [
              Icon(icon, size: VesperMetrics.iconSmall, color: VesperColors.textSecondary),
              const SizedBox(width: VesperMetrics.s3),
              Expanded(
                child: Text(label, style: type.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: VesperMetrics.s3),
              Text(hint, style: type.caption),
            ],
          ),
        ),
      ),
    );
  }
}
