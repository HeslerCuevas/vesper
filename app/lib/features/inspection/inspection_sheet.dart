import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../stream/memory_detail.dart';

/// The inspection view on tablets: a sheet that opens at about 78% of the window and can be
/// dragged taller or dismissed. Following the selection lets the arrow keys move to the
/// previous or next memory without closing it.
class InspectionSheet extends ConsumerWidget {
  const InspectionSheet({required this.initialId, super.key});

  final String initialId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedCardIdProvider) ?? initialId;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.96,
      builder: (context, controller) => MemoryDetail(
        key: ValueKey(id),
        cardId: id,
        scrollController: controller,
        showGrabber: true,
      ),
    );
  }
}
