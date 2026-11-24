import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/connection.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// A quiet, non-blocking strip shown only when no persistent storage was available
/// (spec 01 design, error handling). Capture keeps working; the vault just won't
/// survive closing the tab.
class StorageBanner extends StatelessWidget {
  const StorageBanner({this.backend, super.key});

  /// Overrides [storageBackend] (tests).
  final ValueListenable<StorageBackend>? backend;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<StorageBackend>(
    valueListenable: backend ?? storageBackend,
    builder: (context, value, _) {
      if (value.isPersistent) return const SizedBox.shrink();
      final type = VesperTypography.of(context);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: VesperMetrics.s4,
          vertical: VesperMetrics.s2,
        ),
        decoration: const BoxDecoration(
          color: VesperColors.surface,
          border: Border(bottom: BorderSide(color: VesperColors.hairline)),
        ),
        child: Row(
          children: [
            const Icon(
              VesperIcons.privateSpace,
              size: VesperMetrics.iconSmall,
              color: VesperColors.textSecondary,
            ),
            const SizedBox(width: VesperMetrics.s2),
            Expanded(
              child: Text("Your vault isn't being saved in this browser.", style: type.caption),
            ),
          ],
        ),
      );
    },
  );
}
