import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../connections/connected_memory_tile.dart';
import '../connections/connection_providers.dart';
import 'inspection_widgets.dart';

// The three parts of the inspection view that spec 04 (retrieval and synthesis) fills in:
// the memories this one connects to, contradictions found against older memories, and the
// people it mentions. Until then each one says plainly that it is empty (spec 03, 2.4).
// Spec 04 replaces the body of each slot and keeps the constructor.

/// Memories that connect to this one (Astral Threads).
class ConnectedMemoriesSlot extends ConsumerWidget {
  const ConnectedMemoriesSlot({required this.cardId, super.key});

  final String cardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connections = ref.watch(connectedMemoriesProvider(cardId)).value ?? const [];
    if (connections.isEmpty) {
      return const _Slot(
        title: 'Connected memories',
        empty: 'Nothing here is connected to another memory yet.',
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InspectionHeading('Connected memories'),
          for (final c in connections)
            ConnectedMemoryTile(key: ValueKey(c.threadId), connection: c),
        ],
      ),
    );
  }
}

/// Contradictions against older memories (Phantom Double-Exposure).
class ContradictionsSlot extends ConsumerWidget {
  const ContradictionsSlot({required this.cardId, super.key});

  final String cardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const _Slot(
    title: 'Contradiction alerts',
    empty: 'Nothing in this memory disagrees with an older one.',
  );
}

/// People this memory mentions, linked to their dossiers.
class DossiersSlot extends ConsumerWidget {
  const DossiersSlot({required this.cardId, super.key});

  final String cardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      const _Slot(title: 'People', empty: 'No one is mentioned here yet.');
}

class _Slot extends StatelessWidget {
  const _Slot({required this.title, required this.empty});

  final String title;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: VesperMetrics.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InspectionHeading(title),
          Text(empty, style: type.body),
        ],
      ),
    );
  }
}
