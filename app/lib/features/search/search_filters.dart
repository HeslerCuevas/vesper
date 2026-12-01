import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../theme/pressable.dart';
import '../../theme/swatch_color.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'search_controller.dart';

/// The icon of an interpreted filter (a quiet Lucide outline, never an emoji).
IconData filterIcon(QueryFilter filter) => switch (filter.kind) {
  FilterKind.time => VesperIcons.filterTime,
  FilterKind.modality => switch (filter.key) {
    'modality:audio' => VesperIcons.filterVoice,
    'modality:image' => VesperIcons.filterImage,
    'modality:url' => VesperIcons.filterLink,
    _ => VesperIcons.filterNote,
  },
  FilterKind.person => VesperIcons.filterPerson,
  FilterKind.place => VesperIcons.filterPlace,
  FilterKind.weather => VesperIcons.filterWeather,
  FilterKind.dayPart => VesperIcons.filterDayPart,
  FilterKind.mood => VesperIcons.filterMood,
  FilterKind.color => VesperIcons.filterColor,
  FilterKind.layout => VesperIcons.filterLayout,
};

/// One interpreted part of the query as a removable chip: an icon, plain words and a small
/// remove mark. Tapping it removes the filter (Requirement 2.5).
class InterpretedChip extends StatelessWidget {
  const InterpretedChip({required this.filter, required this.onRemove, super.key});

  final QueryFilter filter;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Pressable(
      onTap: onRemove,
      semanticLabel: 'Remove filter: ${filter.label}',
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          color: state.hovered ? VesperColors.canvas : VesperColors.elevated,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s3, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(filterIcon(filter), size: 14, color: VesperColors.textSecondary),
              const SizedBox(width: VesperMetrics.s2),
              Text(filter.label, style: type.label.copyWith(fontSize: 13)),
              const SizedBox(width: VesperMetrics.s2),
              const Icon(VesperIcons.removeFilter, size: 14, color: VesperColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// A one-click vibe filter with its count (Requirement 3.2).
class VibeChip extends StatelessWidget {
  const VibeChip({
    required this.vibe,
    required this.count,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Vibe vibe;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final label = QueryPlan.moodLabel(vibe);
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: '$label, $count ${count == 1 ? 'memory' : 'memories'}',
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          color: selected || state.hovered ? VesperColors.elevated : VesperColors.canvas,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s3, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: type.label.copyWith(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? VesperColors.textPrimary : VesperColors.textSecondary,
                ),
              ),
              const SizedBox(width: VesperMetrics.s2),
              Text('$count', style: type.caption),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the twelve color swatches (Requirement 4.3): a small round dot of a muted archival
/// pigment inside a 1 dp warm-stone ring, with a brighter 2 dp ring when picked. The dot is
/// only a picture of the color; the search matches on the lexicon color, not on this pigment.
class ColorSwatchChip extends StatelessWidget {
  const ColorSwatchChip({
    required this.name,
    required this.selected,
    required this.onTap,
    super.key,
  });

  /// A lexicon name such as `purple`.
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = mutedSwatchColor(name);
    return Pressable(
      onTap: onTap,
      selected: selected,
      radius: 16,
      semanticLabel: 'Color: $name',
      builder: (context, state) => SizedBox.square(
        dimension: 32,
        child: Center(
          // The ring is a filled disc behind the dot, so no colored border is drawn. At rest it is
          // warm stone (`mist`) at about half strength; hover lifts it, and a pick makes it 2 dp
          // alabaster.
          child: AnimatedContainer(
            duration: VesperMetrics.micro,
            width: 24,
            height: 24,
            padding: EdgeInsets.all(selected ? 2 : 1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? VesperColors.textPrimary
                  : VesperColors.mist.withValues(alpha: state.hovered ? 0.85 : 0.5),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: color ?? VesperColors.mist),
            ),
          ),
        ),
      ),
    );
  }
}

/// The search area under the field: what the query was understood as, one-click vibes and a
/// row of colors. It shows while the field has focus or a search is in use.
class SearchFiltersPanel extends ConsumerWidget {
  const SearchFiltersPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchControllerProvider);
    final counts = ref.watch(vibeCountsProvider);
    final controller = ref.read(searchControllerProvider.notifier);
    final compact = Breakpoint.of(context).isCompact;
    final filters = state.query.trim().isEmpty ? const <QueryFilter>[] : state.plan.filters;
    final showPickers = ref.watch(filtersOpenProvider) || state.hasPickedFilter;

    Widget row(List<Widget> children) => compact
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, c) in children.indexed) ...[
                  if (i > 0) const SizedBox(width: VesperMetrics.s2),
                  c,
                ],
              ],
            ),
          )
        : Wrap(spacing: VesperMetrics.s2, runSpacing: VesperMetrics.s2, children: children);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (filters.isNotEmpty) ...[
          Wrap(
            spacing: VesperMetrics.s2,
            runSpacing: VesperMetrics.s2,
            children: [
              for (final f in filters)
                InterpretedChip(filter: f, onRemove: () => controller.removeFilter(f.key)),
            ],
          ),
          if (showPickers) const SizedBox(height: VesperMetrics.s3),
        ],
        if (showPickers) ...[
          row([
            for (final v in Vibe.values)
              VibeChip(
                vibe: v,
                count: counts[v] ?? 0,
                selected: state.vibes.contains(v),
                onTap: () => controller.toggleVibe(v),
              ),
          ]),
          const SizedBox(height: VesperMetrics.s2),
          row([
            for (final name in colorSwatchNames)
              ColorSwatchChip(
                name: name,
                selected: state.swatches.contains(name),
                onTap: () => controller.toggleSwatch(name),
              ),
          ]),
        ],
      ],
    );
  }
}

/// The small "Filters" button beside the search field. It folds the vibe chips and the color
/// swatches in and out, so a plain text search stays uncluttered. While a vibe or a color is
/// picked those rows stay open, and a quiet terracotta dot says how many are picked.
class FiltersToggle extends ConsumerWidget {
  const FiltersToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final open = ref.watch(filtersOpenProvider);
    final picked = ref.watch(searchControllerProvider.select((s) => s.pickedFilterCount));
    final expanded = open || picked > 0;
    return Pressable(
      onTap: ref.read(filtersOpenProvider.notifier).toggle,
      selected: expanded,
      semanticLabel: picked > 0 ? 'Filters, $picked picked' : 'Filters',
      builder: (context, state) => SizedBox(
        height: VesperMetrics.searchHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: expanded || state.hovered ? VesperColors.elevated : VesperColors.canvas,
            borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
            border: Border.all(color: VesperColors.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s3),
            // The Pressable already names the button, so its inner text is not read twice.
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    VesperIcons.filters,
                    size: VesperMetrics.iconSmall,
                    color: expanded ? VesperColors.textPrimary : VesperColors.textSecondary,
                  ),
                  const SizedBox(width: VesperMetrics.s2),
                  Text(
                    'Filters',
                    style: type.label.copyWith(
                      fontSize: 13,
                      color: expanded ? VesperColors.textPrimary : VesperColors.textSecondary,
                    ),
                  ),
                  if (picked > 0) ...[
                    const SizedBox(width: VesperMetrics.s2),
                    Text('$picked', style: type.caption.copyWith(color: VesperColors.accentText)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
