import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../fx/portrait_silhouette.dart';
import '../../fx/wax_seal.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_motion.dart';
import '../../theme/vesper_typography.dart';
import '../stream/quiet_timestamp.dart';
import 'dossier_providers.dart';

/// "6 memories", "1 memory".
String memoryCount(int n) => n == 1 ? '1 memory' : '$n memories';

/// One person in the Dossiers section (spec 04, task 8.2): a hairline card with the generated
/// portrait, the person's name in the serif face, how many memories mention them and when the
/// latest was kept, and the terracotta wax seal stamped in its corner.
class DossierCard extends ConsumerWidget {
  const DossierCard({required this.entry, required this.onTap, super.key});

  final DossierEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final now = ref.watch(nowProvider);
    final d = entry.dossier;
    final trait = d.aggregatedTraits.isEmpty ? null : d.aggregatedTraits.first.text;
    final count = memoryCount(entry.mentions.length);
    final last = quietTimestamp(entry.lastMention, now: now);

    return Pressable(
      onTap: onTap,
      radius: VesperMetrics.radiusCard,
      semanticLabel: '${d.name}. Mentioned in $count. Last mentioned $last.',
      builder: (context, state) => PressScale(
        pressed: state.pressed,
        child: AnimatedContainer(
          duration: VesperMetrics.micro,
          decoration: BoxDecoration(
            color: state.hovered ? VesperColors.elevated : VesperColors.surface,
            borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
            border: Border.all(color: VesperColors.hairline),
          ),
          padding: const EdgeInsets.all(VesperMetrics.s5),
          child: ExcludeSemantics(
            child: Stack(
              children: [
                Padding(
                  // Room for the seal in the corner.
                  padding: const EdgeInsets.only(right: 44),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PortraitSilhouette(seed: d.id),
                      const SizedBox(width: VesperMetrics.s4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: type.cardTitle,
                            ),
                            const SizedBox(height: VesperMetrics.s1),
                            Text('Mentioned in $count', style: type.caption),
                            Text('Last mentioned $last', style: type.caption),
                            if (trait != null) ...[
                              const SizedBox(height: VesperMetrics.s2),
                              Text(
                                trait,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: type.body,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: WaxSeal(initial: WaxSeal.initialOf(d.name), seed: d.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
