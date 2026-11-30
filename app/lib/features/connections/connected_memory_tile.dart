import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../inspection/inspection_actions.dart';
import '../stream/card_text.dart';
import '../stream/stream_providers.dart';
import 'connection_providers.dart';

/// The Lucide glyph of a way of keeping a memory. One quiet outline mark per modality, never a
/// text pill and never an emoji.
IconData modalityIcon(Modality kind) => switch (kind) {
  Modality.text => VesperIcons.note,
  Modality.audio => VesperIcons.voice,
  Modality.image => VesperIcons.image,
  Modality.url => VesperIcons.link,
  Modality.file => VesperIcons.file,
};

/// What a modality is called to someone who cannot see its icon.
String modalityName(Modality kind) => switch (kind) {
  Modality.text => 'Note',
  Modality.audio => 'Voice note',
  Modality.image => 'Picture',
  Modality.url => 'Link',
  Modality.file => 'File',
};

/// The distinct modalities of [card], in the order its inputs were kept.
List<Modality> modalitiesOf(MemoryCard card) => [
  for (final k in {...card.modalities, for (final r in card.rawInputs) r.kind}) k,
];

/// One connected memory: its modality icons, its serif title and why it is connected. Tapping
/// it opens that memory (Requirement 8.3).
class ConnectedMemoryTile extends ConsumerWidget {
  const ConnectedMemoryTile({required this.connection, super.key});

  final ConnectedMemory connection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(cardProvider(connection.otherCardId)).value;
    if (card == null) return const SizedBox.shrink();
    final type = VesperTypography.of(context);
    final kinds = modalitiesOf(card);
    final title = cardTitle(card);
    final kindNames = kinds.map(modalityName).join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s2),
      child: Pressable(
        onTap: () => ref.read(inspectionActionsProvider).open(context, card.id),
        semanticLabel: 'Open connected memory: $title. $kindNames.',
        builder: (context, state) => AnimatedContainer(
          duration: VesperMetrics.micro,
          padding: const EdgeInsets.all(VesperMetrics.s3),
          decoration: BoxDecoration(
            color: state.hovered ? VesperColors.elevated : VesperColors.surface,
            borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
            border: Border.all(color: VesperColors.hairline),
          ),
          child: ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final kind in kinds)
                        Padding(
                          padding: const EdgeInsets.only(right: VesperMetrics.s2),
                          child: Icon(
                            modalityIcon(kind),
                            size: VesperMetrics.iconSmall,
                            color: VesperColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: type.cardTitle.copyWith(fontSize: 16),
                      ),
                      if (connection.explanation.trim().isNotEmpty) ...[
                        const SizedBox(height: VesperMetrics.s1),
                        Text(connection.explanation.trim(), style: type.caption),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
