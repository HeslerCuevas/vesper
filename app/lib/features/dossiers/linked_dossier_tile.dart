import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/sections.dart';
import '../../fx/wax_seal.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'dossier_card.dart';
import 'dossier_providers.dart';

/// A person a memory mentions, in the inspection view: their small wax seal, their name and how
/// many memories mention them. Tapping it opens their dossier (spec 04, task 8.2).
class LinkedDossierTile extends StatelessWidget {
  const LinkedDossierTile({required this.entry, super.key});

  final DossierEntry entry;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final d = entry.dossier;
    final count = memoryCount(entry.mentions.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s2),
      child: Pressable(
        onTap: () => context.go('${VesperSections.dossiers.path}/${d.id}'),
        semanticLabel: 'Open the dossier of ${d.name}. Mentioned in $count.',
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
              children: [
                WaxSeal(initial: WaxSeal.initialOf(d.name), seed: d.id, size: 28),
                const SizedBox(width: VesperMetrics.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.name, style: type.cardTitle.copyWith(fontSize: 16)),
                      Text('Mentioned in $count', style: type.caption),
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
