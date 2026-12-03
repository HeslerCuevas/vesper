import 'package:material_ui/material_ui.dart';

import '../../theme/pressable.dart';
import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'astral_scene.dart';

/// The `Clusters` view: one card for each constellation with its topic, how many memories it
/// holds, the first few of them, and one tap to see the group on the map.
class AstralClusterCards extends StatelessWidget {
  const AstralClusterCards({
    required this.scene,
    required this.onShowOnMap,
    required this.onOpenMemory,
    this.bottomPadding = 0,
    super.key,
  });

  final AstralScene scene;

  /// Jump to the map, centred on this constellation.
  final ValueChanged<int> onShowOnMap;

  /// Open a memory in full.
  final ValueChanged<String> onOpenMemory;

  /// Room under the last card, for a bottom bar.
  final double bottomPadding;

  /// How many memory titles a card lists before "and N more".
  static const shown = 4;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final two = constraints.maxWidth >= 720;
      final pad = constraints.maxWidth < 600 ? VesperMetrics.s4 : VesperMetrics.s10;
      final width = constraints.maxWidth - pad * 2;
      final cardWidth = two ? (width - VesperMetrics.cardGapWide) / 2 : width;
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s2, pad, bottomPadding + VesperMetrics.s6),
        child: Wrap(
          spacing: VesperMetrics.cardGapWide,
          runSpacing: VesperMetrics.cardGapCompact,
          children: [
            for (var c = 0; c < scene.clusters.length; c++)
              SizedBox(
                width: cardWidth,
                child: _ClusterCard(
                  scene: scene,
                  cluster: c,
                  onShowOnMap: () => onShowOnMap(c),
                  onOpenMemory: onOpenMemory,
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _ClusterCard extends StatelessWidget {
  const _ClusterCard({
    required this.scene,
    required this.cluster,
    required this.onShowOnMap,
    required this.onOpenMemory,
  });

  final AstralScene scene;
  final int cluster;
  final VoidCallback onShowOnMap;
  final ValueChanged<String> onOpenMemory;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final stars = scene.starsOf(cluster);
    final count = stars.length;
    final name = scene.clusterName(cluster);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VesperColors.surface,
        borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
        border: Border.all(color: VesperColors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(VesperMetrics.cardPaddingCompact),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(name, style: type.cardTitle)),
            const SizedBox(height: VesperMetrics.s1),
            Text(count == 1 ? '1 memory' : '$count memories', style: type.caption),
            const SizedBox(height: VesperMetrics.s3),
            for (final i in stars.take(AstralClusterCards.shown))
              Pressable(
                onTap: () => onOpenMemory(scene.ids[i]),
                semanticLabel: 'Open the memory: ${scene.titles[i]}',
                builder: (context, state) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s1 + 1),
                  child: Text(
                    scene.titles[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.body.copyWith(
                      color: state.hovered ? VesperColors.textPrimary : VesperColors.textStrong,
                    ),
                  ),
                ),
              ),
            if (count > AstralClusterCards.shown)
              Padding(
                padding: const EdgeInsets.only(top: VesperMetrics.s1),
                child: Text('and ${count - AstralClusterCards.shown} more', style: type.caption),
              ),
            const SizedBox(height: VesperMetrics.s4),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: 'Show on map',
                icon: VesperIcons.astralSea,
                semanticLabel: 'Show $name on the map',
                onPressed: onShowOnMap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
