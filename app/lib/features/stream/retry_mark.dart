import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/digest_providers.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';

/// The subtle retry icon on a card whose digestion left steps undone (spec 02 task 6.5,
/// Requirement 7.4). One small outline icon, no label, no badge. Tapping it re-queues only
/// the failed steps; the card goes back to the quiet "Divining..." line while they run.
class RetryMark extends ConsumerWidget {
  const RetryMark({required this.cardId, required this.color, super.key});

  final String cardId;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      label: 'Try the unfinished steps again',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ref.read(outboxWorkerProvider).retryFailed(cardId),
        // 4 dp around a 16 dp icon: a 24 dp target.
        child: Padding(
          padding: const EdgeInsets.all(VesperMetrics.s1),
          child: Icon(VesperIcons.retry, size: VesperMetrics.iconSmall, color: color),
        ),
      ),
    );
  }
}
