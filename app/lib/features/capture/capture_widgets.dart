import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/cards/capture_draft.dart';
import '../../theme/capture_button.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import 'capture_controller.dart';
import 'evp_waveform.dart';
import 'web_input_bridge.dart';

/// The browser paste and drop bridge. Overridden in tests with a fake.
final webInputBridgeProvider = Provider<WebInputBridge>((ref) {
  final bridge = createWebInputBridge();
  ref.onDispose(bridge.detach);
  return bridge;
});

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

/// The single capture doorway (GR-01, spec 02 task 2.2): one text field, an attach
/// button, a microphone and one send action. No required fields, no mode selector.
///
/// Medium and wider layouts get a bar docked at the bottom of the stream; phones get a
/// dock in the thumb zone above the bottom bar (it rises with the keyboard because the
/// scaffold resizes). Both are this widget with different sizing.
class CaptureSurface extends ConsumerStatefulWidget {
  const CaptureSurface({required this.dock, super.key});

  /// Phone dock (44 dp controls, icon-only send) or desktop bar.
  final bool dock;

  @override
  ConsumerState<CaptureSurface> createState() => _CaptureSurfaceState();
}

class _CaptureSurfaceState extends ConsumerState<CaptureSurface> {
  late final WebInputBridge _bridge;
  final _armed = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _bridge = ref.read(webInputBridgeProvider)
      ..attach((files) => unawaited(ref.read(captureControllerProvider.notifier).addFiles(files)));
  }

  @override
  void dispose() {
    _bridge.detach();
    _armed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(captureControllerProvider);
    final controller = ref.read(captureControllerProvider.notifier);
    final type = VesperTypography.of(context);
    final dragging = _bridge.dragging;
    final control = widget.dock ? VesperMetrics.minTouchTarget - 4 : VesperMetrics.searchHeight;

    return ValueListenableBuilder<bool>(
      valueListenable: dragging,
      builder: (context, dropping, _) => AnimatedContainer(
        duration: VesperMetrics.micro,
        padding: EdgeInsets.all(widget.dock ? VesperMetrics.s1 : VesperMetrics.s3),
        decoration: BoxDecoration(
          color: dropping ? VesperColors.elevated : VesperColors.surface,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.attachments.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: VesperMetrics.s2),
                child: AttachmentChips(
                  attachments: state.attachments,
                  onRemove: controller.removeAttachment,
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!widget.dock) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      VesperMetrics.s2,
                      0,
                      VesperMetrics.s2,
                      VesperMetrics.s3 - 2,
                    ),
                    child: Icon(
                      VesperIcons.privateSpace,
                      size: VesperMetrics.iconSmall,
                      color: VesperColors.textSecondary,
                    ),
                  ),
                ],
                _IconAction(
                  icon: VesperIcons.attach,
                  label: 'Attach images or PDFs',
                  size: control,
                  onTap: state.recording ? null : () => unawaited(controller.pickFiles()),
                ),
                const SizedBox(width: VesperMetrics.s1),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: VesperMetrics.micro,
                    child: state.recording
                        ? RecordingStrip(
                            key: const ValueKey('strip'),
                            state: state,
                            height: control,
                          )
                        : CaptureField(
                            key: const ValueKey('field'),
                            height: control,
                            dropping: dropping,
                            dock: widget.dock,
                          ),
                  ),
                ),
                const SizedBox(width: VesperMetrics.s1),
                _IconAction(
                  icon: VesperIcons.brainDump,
                  label: state.brainDump
                      ? 'Stop the Brain Dump and capture'
                      : 'Start a Brain Dump, up to 10 minutes',
                  size: control,
                  active: state.brainDump,
                  onTap: state.recording && !state.brainDump
                      ? null
                      : () => unawaited(
                          state.brainDump
                              ? controller.submit()
                              : controller.startRecording(toggle: true, brainDump: true),
                        ),
                ),
                MicButton(size: control, armed: _armed),
                SizedBox(width: widget.dock ? VesperMetrics.s1 : VesperMetrics.s2),
                // Never dimmed: with nothing to send it simply puts the cursor in the field.
                CaptureButton(
                  height: control,
                  iconOnly: widget.dock,
                  onPressed: state.canSend
                      ? () => unawaited(controller.submit())
                      : ref.read(captureFocusNodeProvider).requestFocus,
                ),
              ],
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _armed,
              builder: (context, armed, _) {
                final line = switch (state.phase) {
                  RecordingPhase.holding =>
                    armed ? 'Release to cancel.' : 'Release to send. Slide away to cancel.',
                  RecordingPhase.brainDump => brainDumpHint,
                  _ => state.notice,
                };
                if (line == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    VesperMetrics.s2,
                    VesperMetrics.s2,
                    VesperMetrics.s2,
                    0,
                  ),
                  child: GestureDetector(
                    onTap: controller.clearNotice,
                    child: Text(line, style: type.caption),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The text input. `Enter` sends, `Shift+Enter` adds a newline (Requirement 1.3). It
/// grows to five lines, then scrolls.
class CaptureField extends ConsumerWidget {
  const CaptureField({
    this.height = VesperMetrics.inputHeight,
    this.dropping = false,
    this.dock = false,
    super.key,
  });

  final double height;

  /// Files are being dragged over the page.
  final bool dropping;

  /// The phone dock has less room, so its hint is shorter.
  final bool dock;

  static const maxLines = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final controller = ref.read(captureControllerProvider.notifier);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (node, event) {
          final enter =
              event.logicalKey == LogicalKeyboardKey.enter ||
              event.logicalKey == LogicalKeyboardKey.numpadEnter;
          if (!enter || event is! KeyDownEvent) return KeyEventResult.ignored;
          if (HardwareKeyboard.instance.isShiftPressed) return KeyEventResult.ignored;
          // Enter that commits an IME composition (CJK, accents) is not a send.
          final composing = controller.textController.value.composing;
          if (composing.isValid && !composing.isCollapsed) return KeyEventResult.ignored;
          unawaited(controller.submit());
          return KeyEventResult.handled;
        },
        child: TextField(
          controller: controller.textController,
          focusNode: ref.watch(captureFocusNodeProvider),
          style: type.label.copyWith(fontWeight: FontWeight.w400),
          cursorColor: VesperColors.accent,
          minLines: 1,
          maxLines: maxLines,
          maxLength: 50000,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => unawaited(controller.submit()),
          decoration: InputDecoration(
            hintText: dropping
                ? 'Drop images or PDFs to attach them'
                : (dock ? 'Write a memory' : 'Write a memory in a sentence'),
            hintMaxLines: 1,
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
      ),
    );
  }
}

/// The one line under the bar during a Brain Dump.
const brainDumpHint =
    'Brain Dump: talk for as long as you like, up to 10 minutes. Tap again to finish.';

/// Shown in place of the field while recording: the live EVP waveform and the elapsed
/// time, in warm stone.
class RecordingStrip extends StatelessWidget {
  const RecordingStrip({required this.state, required this.height, super.key});

  final CaptureState state;
  final double height;

  static String clock(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Semantics(
      liveRegion: true,
      label: state.brainDump
          ? 'Brain Dump, ${clock(state.elapsed)} of 10:00'
          : 'Recording, ${clock(state.elapsed)}',
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: VesperMetrics.s4),
        decoration: BoxDecoration(
          color: VesperColors.canvas,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(
          children: [
            Icon(
              state.brainDump ? VesperIcons.brainDump : VesperIcons.voice,
              size: VesperMetrics.iconSmall,
              color: VesperColors.textSecondary,
            ),
            const SizedBox(width: VesperMetrics.s3),
            Text(clock(state.elapsed), style: type.label.copyWith(fontWeight: FontWeight.w400)),
            const SizedBox(width: VesperMetrics.s3),
            Expanded(child: EvpWaveform(amplitudes: state.amplitudes, height: 20)),
          ],
        ),
      ),
    );
  }
}

/// A quiet icon control with a hover step and a visible keyboard focus ring.
class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.label,
    required this.size,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final double size;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (context, state) => AnimatedContainer(
      duration: VesperMetrics.micro,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: state.hovered || active ? VesperColors.elevated : null,
        borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
      ),
      child: Icon(
        icon,
        size: VesperMetrics.iconMedium,
        color: onTap == null
            ? VesperColors.textSecondary.withValues(alpha: 0.5)
            : active
            ? VesperColors.accent
            : VesperColors.textPrimary,
      ),
    ),
  );
}

/// The microphone (spec 02 task 2.4).
///
/// - Touch: press and hold records, release sends, and sliding more than 80 dp away
///   before release cancels. A quick tap only shows a hint.
/// - Mouse, trackpad and keyboard: click to start, click again to stop and send.
class MicButton extends ConsumerStatefulWidget {
  const MicButton({required this.size, required this.armed, super.key});

  final double size;

  /// True while a held finger is far enough away that releasing will cancel.
  final ValueNotifier<bool> armed;

  @override
  ConsumerState<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends ConsumerState<MicButton> {
  PointerDeviceKind _kind = PointerDeviceKind.mouse;
  bool _holding = false;

  bool get _touch => _kind == PointerDeviceKind.touch || _kind == PointerDeviceKind.stylus;

  CaptureController get _controller => ref.read(captureControllerProvider.notifier);

  Future<void> _tap() async {
    final state = ref.read(captureControllerProvider);
    if (_touch && !state.recording) {
      _controller.showNotice('Press and hold the microphone to record.');
      return;
    }
    if (state.recording) {
      await _controller.submit();
    } else {
      await _controller.startRecording(toggle: true);
    }
  }

  Future<void> _holdStart() async {
    if (!_touch) return;
    _holding = true;
    widget.armed.value = false;
    await _controller.startRecording();
    // Released while the permission prompt or the recorder was still starting.
    if (!_holding && ref.read(captureControllerProvider).phase == RecordingPhase.holding) {
      await _controller.finishRecording();
    }
  }

  void _holdMove(Offset fromOrigin) {
    if (!_holding) return;
    widget.armed.value = fromOrigin.distance > CaptureController.cancelSlideDistance;
  }

  Future<void> _holdEnd() async {
    if (!_holding) return;
    _holding = false;
    final cancel = widget.armed.value;
    widget.armed.value = false;
    if (ref.read(captureControllerProvider).phase != RecordingPhase.holding) return;
    if (cancel) {
      await _controller.cancelRecording();
    } else {
      await _controller.finishRecording();
    }
  }

  @override
  Widget build(BuildContext context) {
    final recording = ref.watch(captureControllerProvider.select((s) => s.recording));
    // During a Brain Dump the Brain Dump control is the lit one; this stays a plain stop.
    final brainDump = ref.watch(captureControllerProvider.select((s) => s.brainDump));
    return Listener(
      onPointerDown: (e) => _kind = e.kind,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onLongPressStart: (_) => unawaited(_holdStart()),
        onLongPressMoveUpdate: (d) => _holdMove(d.offsetFromOrigin),
        onLongPressEnd: (_) => unawaited(_holdEnd()),
        onLongPressCancel: () => unawaited(_holdEnd()),
        child: _IconAction(
          icon: VesperIcons.microphone,
          label: recording ? 'Stop recording and capture' : 'Record a voice note',
          size: widget.size,
          active: recording && !brainDump,
          onTap: () => unawaited(_tap()),
        ),
      ),
    );
  }
}

/// What is attached to the draft: one quiet hairline chip per file, with a remove
/// button. These are the draft's chips, not a badge on a card.
class AttachmentChips extends StatelessWidget {
  const AttachmentChips({required this.attachments, required this.onRemove, super.key});

  final List<CaptureAttachment> attachments;
  final void Function(String mediaId) onRemove;

  static IconData iconFor(Modality kind) => switch (kind) {
    Modality.image => VesperIcons.image,
    Modality.audio => VesperIcons.voice,
    _ => VesperIcons.file,
  };

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Wrap(
      spacing: VesperMetrics.s2,
      runSpacing: VesperMetrics.s2,
      children: [
        for (final a in attachments)
          Container(
            height: VesperMetrics.iconButton,
            padding: const EdgeInsets.only(left: VesperMetrics.s3),
            decoration: BoxDecoration(
              color: VesperColors.canvas,
              borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
              border: Border.all(color: VesperColors.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  iconFor(a.kind),
                  size: VesperMetrics.iconSmall,
                  color: VesperColors.textSecondary,
                ),
                const SizedBox(width: VesperMetrics.s2),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(
                    a.fileName,
                    style: type.caption.copyWith(color: VesperColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Pressable(
                  onTap: () => onRemove(a.media.id),
                  semanticLabel: 'Remove ${a.fileName}',
                  builder: (context, state) => SizedBox(
                    width: VesperMetrics.iconButton,
                    height: VesperMetrics.iconButton,
                    child: Icon(
                      VesperIcons.close,
                      size: VesperMetrics.iconSmall,
                      color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
