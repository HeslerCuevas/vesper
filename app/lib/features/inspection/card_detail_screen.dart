import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/sections.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../stream/memory_detail.dart';
import '../stream/stream_chrome.dart';

/// A memory full screen, on phones.
class CardDetailScreen extends StatelessWidget {
  const CardDetailScreen({required this.cardId, super.key});

  final String cardId;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(VesperMetrics.s2, VesperMetrics.s2, 0, 0),
            child: QuietIconButton(
              icon: VesperIcons.back,
              label: 'Back',
              onTap: () =>
                  context.canPop() ? context.pop() : context.go(VesperSections.stream.path),
            ),
          ),
          Expanded(
            child: MemoryDetail(
              cardId: cardId,
              padding: const EdgeInsets.fromLTRB(
                VesperMetrics.s5,
                VesperMetrics.s2,
                VesperMetrics.s5,
                VesperMetrics.s5,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
