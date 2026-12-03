import 'package:material_ui/material_ui.dart';

import '../../theme/quiet_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// One row of Settings with an action: the title and a quiet description stacked on the left,
/// and a button of one fixed size ([buttonWidth] by [buttonHeight]) on the right. Every action
/// in Settings (Reset, Export, Choose file and the Seance demo controls) uses it, so the
/// buttons line up and read the same.
class SettingsActionRow extends StatelessWidget {
  const SettingsActionRow({
    required this.title,
    required this.description,
    required this.button,
    required this.onPressed,
    this.message,
    this.messageIsGood = true,
    this.buttonSemanticLabel,
    super.key,
  });

  final String title;
  final String description;

  /// The short label on the button.
  final String button;
  final VoidCallback? onPressed;

  /// What the last press did, in a sentence, shown under the description.
  final String? message;

  /// Whether [message] is a normal outcome (primary text) rather than a problem (terracotta).
  final bool messageIsGood;

  /// A longer name for assistive technology than [button].
  final String? buttonSemanticLabel;

  static const double buttonWidth = 120;
  static const double buttonHeight = 40;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.label),
                const SizedBox(height: VesperMetrics.s1),
                Text(description, style: type.caption),
                if (message != null) ...[
                  const SizedBox(height: VesperMetrics.s2),
                  Semantics(
                    liveRegion: true,
                    container: true,
                    child: Text(
                      message!,
                      style: type.caption.copyWith(
                        color: messageIsGood ? VesperColors.textPrimary : VesperColors.accentText,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: VesperMetrics.s4),
          SizedBox(
            width: buttonWidth,
            height: buttonHeight,
            child: QuietButton(
              label: button,
              semanticLabel: buttonSemanticLabel,
              expand: true,
              onPressed: onPressed,
            ),
          ),
        ],
      ),
    );
  }
}
