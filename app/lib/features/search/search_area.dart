import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../theme/vesper_metrics.dart';
import 'search_controller.dart';
import 'search_filters.dart';

/// The filters under the search field. They show while the field has focus or a search is in
/// use, and fold away otherwise, so a resting stream stays quiet.
class SearchArea extends ConsumerStatefulWidget {
  const SearchArea({super.key});

  @override
  ConsumerState<SearchArea> createState() => _SearchAreaState();
}

class _SearchAreaState extends ConsumerState<SearchArea> {
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _focus = ref.read(searchFocusNodeProvider)..addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(searchControllerProvider.select((s) => s.active));
    final filtersOpen = ref.watch(filtersOpenProvider);
    final show = _focus.hasFocus || active || filtersOpen;
    return AnimatedSize(
      duration: VesperMetrics.standard,
      curve: VesperMetrics.standardCurve,
      alignment: Alignment.topCenter,
      child: show
          ? const Padding(
              padding: EdgeInsets.only(bottom: VesperMetrics.s5),
              child: SearchFiltersPanel(),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
