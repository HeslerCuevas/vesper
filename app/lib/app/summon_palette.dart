import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/vesper_colors.dart';
import '../theme/vesper_icons.dart';
import '../theme/vesper_metrics.dart';
import '../theme/vesper_typography.dart';
import 'sections.dart';

/// One entry of the Summon palette.
@immutable
class SummonCommand {
  const SummonCommand({
    required this.label,
    required this.icon,
    required this.hint,
    required this.run,
  });

  final String label;
  final IconData icon;

  /// Plain-language shortcut hint, for example "G then S".
  final String hint;
  final VoidCallback run;
}

/// The `Ctrl/Cmd + K` palette. Task 6 ships section jumps and quick capture; search of
/// memories joins in spec 04.
class SummonPalette extends StatefulWidget {
  const SummonPalette({required this.commands, super.key});

  final List<SummonCommand> commands;

  static Future<void> show(BuildContext context, List<SummonCommand> commands) => showDialog<void>(
    context: context,
    barrierColor: VesperColors.scrim,
    builder: (_) => SummonPalette(commands: commands),
  );

  /// The default commands: jump to a section, or start a quick capture.
  static List<SummonCommand> defaultCommands({
    required void Function(String path) goTo,
    required VoidCallback quickCapture,
  }) => [
    for (final section in VesperSections.all)
      SummonCommand(
        label: section == VesperSections.settings ? 'Open Settings' : 'Go to ${section.label}',
        icon: section.icon,
        hint: section == VesperSections.settings ? 'G then comma' : 'G then ${section.chordLabel}',
        run: () => goTo(section.path),
      ),
    SummonCommand(label: 'Quick capture', icon: VesperIcons.capture, hint: 'N', run: quickCapture),
  ];

  @override
  State<SummonPalette> createState() => _SummonPaletteState();
}

class _SummonPaletteState extends State<SummonPalette> {
  final _controller = TextEditingController();
  String _query = '';
  int _highlight = 0;

  List<SummonCommand> get _matches {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.commands;
    return [
      for (final c in widget.commands)
        if (c.label.toLowerCase().contains(q)) c,
    ];
  }

  void _run(SummonCommand command) {
    Navigator.of(context).pop();
    command.run();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final matches = _matches;
    if (_highlight >= matches.length) _highlight = matches.isEmpty ? 0 : matches.length - 1;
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
              () => _highlight = matches.isEmpty ? 0 : (_highlight + 1) % matches.length,
            ),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => setState(
              () => _highlight = matches.isEmpty
                  ? 0
                  : (_highlight - 1 + matches.length) % matches.length,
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
                    hintText: 'Jump to a section or start a capture',
                    prefixIcon: Icon(VesperIcons.search, size: VesperMetrics.iconSmall),
                  ),
                  onChanged: (v) => setState(() {
                    _query = v;
                    _highlight = 0;
                  }),
                  onSubmitted: (_) {
                    if (matches.isNotEmpty) _run(matches[_highlight]);
                  },
                ),
              ),
              const Divider(),
              Flexible(
                child: matches.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(VesperMetrics.s5),
                        child: Text('Nothing matches that yet.', style: type.body),
                      )
                    : ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(VesperMetrics.s2),
                        children: [
                          for (final (i, c) in matches.indexed)
                            _PaletteRow(
                              command: c,
                              highlighted: i == _highlight,
                              onTap: () => _run(c),
                            ),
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

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({required this.command, required this.highlighted, required this.onTap});

  final SummonCommand command;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Material(
      color: highlighted ? VesperColors.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: VesperMetrics.s3,
            vertical: VesperMetrics.s3,
          ),
          child: Row(
            children: [
              Icon(command.icon, size: VesperMetrics.iconSmall, color: VesperColors.textSecondary),
              const SizedBox(width: VesperMetrics.s3),
              Expanded(child: Text(command.label, style: type.label)),
              Text(command.hint, style: type.caption),
            ],
          ),
        ),
      ),
    );
  }
}
