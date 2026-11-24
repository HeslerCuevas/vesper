import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../theme/capture_button.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';

/// The single capture input (GR-01): one text field and one send action, with no
/// required fields and no mode selector.
///
/// Sending is wired up by spec 02 (optimistic insert and the digestion outbox). Until
/// then the field and the Capture button only take focus, so nothing the user types is
/// ever discarded behind their back.
class CaptureField extends ConsumerWidget {
  const CaptureField({this.height = VesperMetrics.inputHeight, super.key});

  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    return SizedBox(
      height: height,
      child: TextField(
        focusNode: ref.watch(captureFocusNodeProvider),
        style: type.label.copyWith(fontWeight: FontWeight.w400),
        cursorColor: VesperColors.accent,
        textInputAction: TextInputAction.send,
        decoration: InputDecoration(
          hintText: 'Write a memory in a sentence',
          hintStyle: type.label.copyWith(
            fontWeight: FontWeight.w400,
            color: VesperColors.textSecondary,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: VesperMetrics.s4,
            vertical: VesperMetrics.s3,
          ),
        ),
      ),
    );
  }
}

/// "Saved privately on this device", stated once and plainly.
class PrivacyLine extends StatelessWidget {
  const PrivacyLine({super.key});

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          VesperIcons.privateSpace,
          size: VesperMetrics.iconSmall - 4,
          color: VesperColors.textSecondary,
        ),
        const SizedBox(width: VesperMetrics.s2),
        Text('Saved privately on this device', style: type.caption),
      ],
    );
  }
}

/// Phones: a card at the end of the stream with a serif prompt, a 44 dp input and a
/// full-width Capture button.
class InlineCaptureCard extends ConsumerWidget {
  const InlineCaptureCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    return Container(
      padding: const EdgeInsets.all(VesperMetrics.cardPaddingCompact),
      decoration: BoxDecoration(
        color: VesperColors.surface,
        borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
        border: Border.all(color: VesperColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('A thought worth keeping', style: type.cardTitle),
          const SizedBox(height: VesperMetrics.s4),
          const CaptureField(),
          const SizedBox(height: VesperMetrics.s3),
          CaptureButton(
            expand: true,
            height: VesperMetrics.inputHeight,
            onPressed: ref.read(captureFocusNodeProvider).requestFocus,
          ),
          const SizedBox(height: VesperMetrics.s3),
          const PrivacyLine(),
        ],
      ),
    );
  }
}

/// Tablets and desktop: a horizontal quick-capture bar at the end of the stream.
class QuickCaptureBar extends ConsumerWidget {
  const QuickCaptureBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.all(VesperMetrics.s3),
    decoration: BoxDecoration(
      color: VesperColors.surface,
      borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
      border: Border.all(color: VesperColors.hairline),
    ),
    child: Row(
      children: [
        const SizedBox(width: VesperMetrics.s2),
        const Icon(
          VesperIcons.privateSpace,
          size: VesperMetrics.iconSmall,
          color: VesperColors.textSecondary,
        ),
        const SizedBox(width: VesperMetrics.s2),
        const Expanded(child: CaptureField(height: VesperMetrics.searchHeight)),
        const SizedBox(width: VesperMetrics.s3),
        CaptureButton(onPressed: ref.read(captureFocusNodeProvider).requestFocus),
      ],
    ),
  );
}
