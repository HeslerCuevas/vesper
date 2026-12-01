import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../theme/pressable.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../inspection/inspection_actions.dart';
import '../stream/card_text.dart';
import '../stream/card_view_model.dart' show cardByIdProvider;
import '../stream/quiet_timestamp.dart';
import 'serendipity_providers.dart';

/// The Serendipity pairing as a quiet card near the top of the stream (spec 04, task 10.2,
/// Requirement 13.2): an old memory and a recent one, the sentence that joins them, and "Shuffle
/// again". It does not exist while nothing qualifies, and it is a hairline card like the others:
/// no glow, nothing that asks for attention.
class SerendipityCard extends ConsumerWidget {
  const SerendipityCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(serendipityProvider).value;
    if (today == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VesperColors.surface,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: const Padding(
          padding: EdgeInsets.all(VesperMetrics.cardPaddingWide),
          child: SerendipityPairView(),
        ),
      ),
    );
  }
}

/// The content of the pairing: shared by the stream card and the sheet the bottle opens.
class SerendipityPairView extends ConsumerStatefulWidget {
  const SerendipityPairView({this.closeOnOpen = false, super.key});

  /// The view sits in a sheet: opening a memory closes the sheet first.
  final bool closeOnOpen;

  @override
  ConsumerState<SerendipityPairView> createState() => _SerendipityPairViewState();
}

class _SerendipityPairViewState extends ConsumerState<SerendipityPairView> {
  bool _shuffling = false;
  bool _nothingNew = false;

  Future<void> _shuffle() async {
    setState(() {
      _shuffling = true;
      _nothingNew = false;
    });
    final changed = await ref.read(serendipityProvider.notifier).shuffleAgain();
    if (mounted) {
      setState(() {
        _shuffling = false;
        _nothingNew = !changed;
      });
    }
  }

  void _open(String id) {
    if (widget.closeOnOpen) Navigator.of(context, rootNavigator: true).pop();
    ref.read(inspectionActionsProvider).open(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final today = ref.watch(serendipityProvider).value;
    if (today == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(
              VesperIcons.brand,
              size: VesperMetrics.iconSmall,
              color: VesperColors.accent,
            ),
            const SizedBox(width: VesperMetrics.s2),
            Semantics(header: true, child: Text('Serendipity', style: type.label)),
          ],
        ),
        const SizedBox(height: VesperMetrics.s3),
        Text(
          today.explanation,
          style: type.bodyLarge.copyWith(
            fontFamily: type.cardTitle.fontFamily,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: VesperMetrics.s4),
        _Side(cardId: today.oldId, onOpen: _open),
        const SizedBox(height: VesperMetrics.s3),
        _Side(cardId: today.recentId, onOpen: _open),
        const SizedBox(height: VesperMetrics.s4),
        Row(
          children: [
            QuietButton(
              label: 'Shuffle again',
              icon: VesperIcons.retry,
              onPressed: _shuffling ? null : _shuffle,
            ),
            if (_nothingNew) ...[
              const SizedBox(width: VesperMetrics.s3),
              Flexible(child: Text('No other pairing yet.', style: type.caption)),
            ],
          ],
        ),
      ],
    );
  }
}

/// One memory of the pair: when it was kept and its title. A tap opens it.
class _Side extends ConsumerWidget {
  const _Side({required this.cardId, required this.onOpen});

  final String cardId;
  final void Function(String id) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(cardByIdProvider(cardId));
    if (card == null) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final now = ref.watch(nowProvider);
    return Pressable(
      onTap: () => onOpen(cardId),
      semanticLabel: '${cardTitle(card)}. ${quietTimestamp(card.createdAt, now: now)}',
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(quietTimestamp(card.createdAt, now: now), style: type.caption),
            const SizedBox(height: 2),
            Text(
              cardTitle(card),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: type.cardTitle.copyWith(
                decoration: state.hovered ? TextDecoration.underline : TextDecoration.none,
                decorationColor: VesperColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
