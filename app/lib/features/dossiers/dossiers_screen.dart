import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/breakpoints.dart';
import '../../app/sections.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'dossier_card.dart';
import 'dossier_providers.dart';

/// The Dossiers section (spec 04, task 8.2, Requirement 12.3): every person mentioned in two or
/// more memories as a wax-sealed card, the most recently mentioned first.
class DossiersScreen extends ConsumerWidget {
  const DossiersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final bp = Breakpoint.of(context);
    final entries = ref.watch(dossierEntriesProvider);
    final pad = bp.isCompact ? VesperMetrics.s4 : VesperMetrics.s10;
    final columns = bp.columns;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        primary: true,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, VesperMetrics.s12, pad, VesperMetrics.s5),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(VesperSections.dossiers.heading, style: type.hero),
                  ),
                  const SizedBox(height: VesperMetrics.s2),
                  Text(
                    entries.isEmpty
                        ? 'People you mention in two or more memories will appear here.'
                        : 'Everyone your memories remember.',
                    style: type.body,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, VesperMetrics.s10),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final gap = bp.isCompact ? VesperMetrics.s4 : VesperMetrics.s5;
                final width = (constraints.crossAxisExtent - gap * (columns - 1)) / columns;
                return SliverToBoxAdapter(
                  child: Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final e in entries)
                        SizedBox(
                          key: ValueKey(e.dossier.id),
                          width: width,
                          child: DossierCard(
                            entry: e,
                            onTap: () =>
                                context.go('${VesperSections.dossiers.path}/${e.dossier.id}'),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
