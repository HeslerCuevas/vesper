import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/motion.dart';
import '../../data/compile/markdown_export.dart';
import '../../theme/pressable.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../inspection/inspection_actions.dart';
import '../inspection/safe_markdown.dart';
import '../inspection/url_opener.dart';
import '../stream/card_text.dart';
import '../stream/card_view_model.dart' show cardByIdProvider;
import '../stream/divining_line.dart';
import 'compile_controller.dart';
import 'selection_controller.dart';

/// Starts compiling the selection as [mode] and opens the result sheet over whatever is on screen
/// (spec 04, task 11.3). The sheet shows the document as it arrives, or an error with Retry.
Future<void> startCompile(BuildContext context, WidgetRef ref, CompileMode mode) {
  final controller = ref.read(compileControllerProvider.notifier);
  unawaited(controller.run(mode));
  final reduced = ref.read(motionPolicyProvider).isReduced;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: VesperColors.surface,
    barrierColor: VesperColors.scrim,
    constraints: const BoxConstraints(maxWidth: 720),
    sheetAnimationStyle: AnimationStyle(
      duration: reduced ? Duration.zero : VesperMetrics.standard,
      reverseDuration: reduced ? Duration.zero : VesperMetrics.standard,
      curve: VesperMetrics.standardCurve,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(VesperMetrics.radiusCard)),
      side: BorderSide(color: VesperColors.hairline),
    ),
    builder: (sheet) => const CompileSheet(),
  ).whenComplete(controller.reset);
}

/// The result of Compile: the rendered document, its sources, Copy and Download `.md`, or an
/// inline error with Retry. The selection is untouched by any of it.
class CompileSheet extends ConsumerStatefulWidget {
  const CompileSheet({super.key});

  @override
  ConsumerState<CompileSheet> createState() => _CompileSheetState();
}

class _CompileSheetState extends ConsumerState<CompileSheet> {
  String? _notice;
  Timer? _noticeTimer;

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  void _say(String notice) {
    _noticeTimer?.cancel();
    setState(() => _notice = notice);
    _noticeTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  Future<void> _copy(String markdown) async {
    await Clipboard.setData(ClipboardData(text: markdown));
    if (mounted) _say('Copied.');
  }

  Future<void> _download(CompileState state) async {
    final saved = await ref
        .read(markdownExporterProvider)
        .save(fileName: markdownFileName(state.mode.wire, clock.now()), markdown: state.markdown!);
    if (mounted && saved) _say('Saved.');
  }

  /// A citation or a source was tapped: the sheet closes and the memory opens.
  void _openCard(String? id) {
    if (id == null) return;
    Navigator.of(context, rootNavigator: true).pop();
    ref.read(inspectionActionsProvider).openById(id);
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final state = ref.watch(compileControllerProvider);
    final count = state.request?.cards.length ?? ref.watch(selectionProvider).length;
    final height = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height * 0.88),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            VesperMetrics.s6,
            VesperMetrics.s5,
            VesperMetrics.s6,
            VesperMetrics.s5,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(state.mode.label, style: type.drawerTitle),
                        ),
                        const SizedBox(height: VesperMetrics.s1),
                        Text('From $count memories.', style: type.caption),
                      ],
                    ),
                  ),
                  Pressable(
                    onTap: () => Navigator.of(context, rootNavigator: true).pop(),
                    semanticLabel: 'Close',
                    builder: (context, s) => const SizedBox.square(
                      dimension: VesperMetrics.iconButton,
                      child: Icon(
                        VesperIcons.close,
                        size: VesperMetrics.iconSmall,
                        color: VesperColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: VesperMetrics.s4),
              const Divider(),
              const SizedBox(height: VesperMetrics.s4),
              Flexible(child: _body(context, state, type)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, CompileState state, VesperTypography type) {
    switch (state.status) {
      case CompileStatus.idle:
      case CompileStatus.loading:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s6),
          child: Row(
            children: [
              Text('Putting these in order.', style: type.body),
              const SizedBox(width: VesperMetrics.s3),
              const DiviningLine(),
            ],
          ),
        );
      case CompileStatus.failed:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(state.error ?? 'Compile did not work.', style: type.body),
              ),
              if (state.retryable) ...[
                const SizedBox(height: VesperMetrics.s4),
                QuietButton(
                  label: 'Retry',
                  icon: VesperIcons.retry,
                  onPressed: () => unawaited(ref.read(compileControllerProvider.notifier).retry()),
                ),
              ],
            ],
          ),
        );
      case CompileStatus.ready:
        final markdown = state.markdown!;
        final cited = CompiledDocument.citedRefs(markdown)..sort();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectionArea(
                      child: SafeMarkdown(
                        source: markdown,
                        onOpenLink: (url) => unawaited(ref.read(urlOpenerProvider).open(url)),
                        onCite: (ref) => _openCard(state.cardIdOf(ref)),
                      ),
                    ),
                    const SizedBox(height: VesperMetrics.s4),
                    Text('Sources', style: type.label),
                    const SizedBox(height: VesperMetrics.s2),
                    for (final n in cited)
                      if (state.cardIdOf(n) case final id?)
                        _Source(number: n, cardId: id, onOpen: _openCard),
                  ],
                ),
              ),
            ),
            const SizedBox(height: VesperMetrics.s4),
            Row(
              children: [
                QuietButton(
                  label: 'Copy',
                  icon: VesperIcons.copy,
                  onPressed: () => unawaited(_copy(markdown)),
                ),
                const SizedBox(width: VesperMetrics.s2),
                QuietButton(
                  label: 'Download .md',
                  icon: VesperIcons.download,
                  onPressed: () => unawaited(_download(state)),
                ),
                if (_notice != null) ...[
                  const SizedBox(width: VesperMetrics.s3),
                  Semantics(liveRegion: true, child: Text(_notice!, style: type.caption)),
                ],
              ],
            ),
          ],
        );
    }
  }
}

/// One line of the sources list: the number a citation uses and the memory behind it.
class _Source extends ConsumerWidget {
  const _Source({required this.number, required this.cardId, required this.onOpen});

  final int number;
  final String cardId;
  final void Function(String id) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(cardByIdProvider(cardId));
    if (card == null) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    return Pressable(
      onTap: () => onOpen(cardId),
      semanticLabel: 'Source $number, ${cardTitle(card)}',
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '[$number]',
                style: type.caption.copyWith(color: VesperColors.accentText),
              ),
            ),
            Expanded(
              child: Text(
                cardTitle(card),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.body.copyWith(
                  decoration: state.hovered ? TextDecoration.underline : TextDecoration.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
