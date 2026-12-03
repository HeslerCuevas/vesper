import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/widgets.dart' show TextEditingController;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/digest_providers.dart';
import '../../app/providers.dart';
import '../../data/cards/capture_draft.dart';
import '../../data/settings/settings_repository.dart';
import 'capture_services.dart';
import 'context_stamper.dart';
import 'recorder_service.dart';

/// What the microphone is doing. `brainDump` is the long continuous mode (task 8.2).
enum RecordingPhase { idle, holding, toggled, brainDump }

@immutable
class CaptureState {
  const CaptureState({
    this.text = '',
    this.attachments = const [],
    this.phase = RecordingPhase.idle,
    this.elapsed = Duration.zero,
    this.amplitudes = const [],
    this.notice,
    this.alert,
  });

  final String text;
  final List<CaptureAttachment> attachments;
  final RecordingPhase phase;
  final Duration elapsed;

  /// Recent loudness values in `[0, 1]`, oldest first, for the live EVP waveform.
  final List<double> amplitudes;

  /// A one-line, non-blocking hint (microphone off, file too large). Never a dialog.
  final String? notice;

  /// A recorder or permission problem to show once in a snackbar (never a dialog). The shell
  /// shows it and then clears it.
  final String? alert;

  bool get recording => phase != RecordingPhase.idle;

  /// The long continuous mode: up to 10 minutes, split into one card per topic.
  bool get brainDump => phase == RecordingPhase.brainDump;

  /// Something to send: text, a file, or a recording in progress (which sends on stop).
  bool get canSend => recording || text.trim().isNotEmpty || attachments.isNotEmpty;

  CaptureState copyWith({
    String? text,
    List<CaptureAttachment>? attachments,
    RecordingPhase? phase,
    Duration? elapsed,
    List<double>? amplitudes,
    String? notice,
    bool clearNotice = false,
    String? alert,
    bool clearAlert = false,
  }) => CaptureState(
    text: text ?? this.text,
    attachments: attachments ?? this.attachments,
    phase: phase ?? this.phase,
    elapsed: elapsed ?? this.elapsed,
    amplitudes: amplitudes ?? this.amplitudes,
    notice: clearNotice ? null : (notice ?? this.notice),
    alert: clearAlert ? null : (alert ?? this.alert),
  );
}

// ---------------------------------------------------------------- providers

final recorderServiceProvider = Provider<RecorderService>((ref) {
  final recorder = RecordPackageRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});

final filePickerServiceProvider = Provider<FilePickerService>((ref) => const SystemFilePicker());

final hapticsProvider = Provider<Haptics>((ref) => const SystemHaptics());

final captureControllerProvider = NotifierProvider<CaptureController, CaptureState>(
  CaptureController.new,
);

/// The capture surface's brain (spec 02 task 2.1): the draft, its attachments and the
/// microphone. Submitting inserts the card locally and returns; it never awaits the
/// network (GR-02).
class CaptureController extends Notifier<CaptureState> {
  /// One field shared by the desktop bar and the phone dock.
  late final TextEditingController textController;

  static const maxAttachments = 8;
  static const maxAttachmentBytes = 20 * 1024 * 1024;
  static const maxRecording = Duration(minutes: 10);
  static const minRecording = Duration(milliseconds: 600);
  static const waveformBars = 48;
  static const draftDebounce = Duration(milliseconds: 300);

  /// How far a held finger may slide before release cancels (Requirement 1.4).
  static const cancelSlideDistance = 80.0;

  Timer? _persistTimer;
  Timer? _ticker;
  StreamSubscription<double>? _amplitudeSub;
  DateTime? _recordingStartedAt;

  /// Every loudness sample of the recording in progress (about 20 a second, so at most
  /// 12,000 for a 10 minute Brain Dump). At save time they are downsampled to the stored
  /// peak envelope, so the waveform comes from what was actually recorded and is the same
  /// on every platform (spec 03, task 3.1).
  final _samples = <double>[];

  /// The recording being sent is a Brain Dump (set while it stops, read by [submit]).
  bool _sendingBrainDump = false;

  @override
  CaptureState build() {
    textController = TextEditingController()..addListener(_onTextChanged);
    ref.onDispose(() {
      _persistTimer?.cancel();
      _ticker?.cancel();
      _amplitudeSub?.cancel();
      textController
        ..removeListener(_onTextChanged)
        ..dispose();
    });
    scheduleMicrotask(_restoreDraft);
    return const CaptureState();
  }

  // ------------------------------------------------------------------- text

  void _onTextChanged() {
    final text = textController.text;
    if (text == state.text) return;
    state = state.copyWith(text: text);
    _schedulePersist();
  }

  /// Replaces the draft text (used by tests and by restoring a saved draft).
  void setText(String text) {
    if (textController.text != text) textController.text = text;
  }

  void clearNotice() {
    if (state.notice != null) state = state.copyWith(clearNotice: true);
  }

  /// The snackbar was shown: forget it so it is not shown twice.
  void clearAlert() {
    if (state.alert != null) state = state.copyWith(clearAlert: true);
  }

  /// A one-line hint under the capture bar (never a dialog).
  void showNotice(String message) => state = state.copyWith(notice: message);

  // ------------------------------------------------------------ attachments

  /// Stores each file unmodified (GR-04) and attaches it to the draft. Images and PDFs
  /// only; anything else, or anything too large, gets a one-line notice.
  Future<void> addFiles(Iterable<PickedFile> files) async {
    final media = ref.read(mediaStoreProvider);
    var attachments = [...state.attachments];
    String? notice;
    for (final file in files) {
      final mime = MediaMime.normalize(file.mime);
      final isImage = MediaMime.isImage(mime);
      if (!isImage && !MediaMime.isPdf(mime)) {
        notice = 'Only images and PDFs can be attached.';
        continue;
      }
      if (file.bytes.length > maxAttachmentBytes) {
        notice = '${file.name} is larger than 20 MB.';
        continue;
      }
      if (attachments.length >= maxAttachments) {
        notice = 'A memory can hold up to $maxAttachments attachments.';
        break;
      }
      final stored = await media.put(file.bytes, mime: mime);
      if (attachments.any((a) => a.media.id == stored.id)) continue;
      attachments = [
        ...attachments,
        CaptureAttachment(
          media: stored,
          fileName: file.name,
          kind: isImage ? Modality.image : Modality.file,
        ),
      ];
    }
    state = state.copyWith(attachments: attachments, notice: notice, clearNotice: notice == null);
    _schedulePersist();
  }

  /// Opens the system picker and attaches what the user chose.
  Future<void> pickFiles() async {
    final picked = await ref.read(filePickerServiceProvider).pick();
    if (picked.isNotEmpty) await addFiles(picked);
  }

  void removeAttachment(String mediaId) {
    state = state.copyWith(
      attachments: [
        for (final a in state.attachments)
          if (a.media.id != mediaId) a,
      ],
    );
    _schedulePersist();
  }

  // -------------------------------------------------------------- recording

  /// Starts recording. [toggle] is the click-to-start, click-to-stop mode of pointer
  /// devices; otherwise the caller holds the button ([RecordingPhase.holding]).
  ///
  /// [brainDump] is the long continuous mode (Requirement 5.1): always click to start and
  /// click to stop, shows the elapsed time and the live waveform, and ends by itself at
  /// [maxRecording].
  Future<void> startRecording({bool toggle = false, bool brainDump = false}) async {
    if (state.recording) return;
    final recorder = ref.read(recorderServiceProvider);
    final bool allowed;
    try {
      allowed = await recorder.ensurePermission();
    } on Object {
      state = state.copyWith(notice: _micOff, alert: _micDenied);
      return;
    }
    if (!allowed) {
      // Text and attachments keep working: one inline line and one snackbar, no dialog
      // (Requirement 1.7).
      state = state.copyWith(notice: _micOff, alert: _micDenied);
      return;
    }
    // The user may have released the button while the permission prompt was up.
    if (state.recording) return;
    try {
      await recorder.start();
    } on Object catch (e) {
      state = state.copyWith(notice: _micOff, alert: _recorderProblem(e));
      return;
    }
    ref.read(hapticsProvider).recordingStarted();
    _recordingStartedAt = clock.now();
    state = state.copyWith(
      phase: brainDump
          ? RecordingPhase.brainDump
          : (toggle ? RecordingPhase.toggled : RecordingPhase.holding),
      elapsed: Duration.zero,
      amplitudes: const [],
      clearNotice: true,
    );
    _samples.clear();
    _amplitudeSub = recorder.amplitudes.listen(_onAmplitude);
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  }

  static const _micOff = 'The microphone is off. You can still type or attach files.';
  static const _micDenied =
      'Vesper needs microphone access to record. Allow it in your device settings.';

  static String _recorderProblem(Object error) => error is RecorderException
      ? error.message
      : 'The recording could not start. Check the microphone and try again.';

  void _onAmplitude(double value) {
    _samples.add(value);
    final next = [...state.amplitudes, value];
    if (next.length > waveformBars) next.removeRange(0, next.length - waveformBars);
    state = state.copyWith(amplitudes: next);
  }

  void _tick() {
    final started = _recordingStartedAt;
    if (started == null) return;
    final elapsed = clock.now().difference(started);
    state = state.copyWith(elapsed: elapsed);
    if (elapsed >= maxRecording) unawaited(finishRecording());
  }

  void _stopTimers() {
    _ticker?.cancel();
    _ticker = null;
    _amplitudeSub?.cancel();
    _amplitudeSub = null;
    _recordingStartedAt = null;
  }

  /// Stops recording and sends the capture: the voice clip joins the typed text and any
  /// attachments as ONE card. A tap shorter than [minRecording] is discarded.
  Future<String?> finishRecording() async {
    if (!state.recording) return null;
    final recorder = ref.read(recorderServiceProvider);
    final wasBrainDump = state.brainDump;
    _stopTimers();
    state = state.copyWith(phase: RecordingPhase.idle, elapsed: Duration.zero);
    final RecordedAudio? audio;
    try {
      audio = await recorder.stop();
    } on Object {
      state = state.copyWith(alert: 'The recording could not be saved. Try again.');
      return null;
    }
    if (audio == null || audio.durationSec * 1000 < minRecording.inMilliseconds) {
      return null;
    }
    final samples = [..._samples];
    _samples.clear();
    final stored = await ref
        .read(mediaStoreProvider)
        .put(
          audio.bytes,
          mime: audio.mime,
          durationSec: audio.durationSec,
          // No samples (a recorder that reports none) leaves the peaks to be read from the
          // file the first time the waveform is drawn.
          peaks: samples.isEmpty ? null : PeakEnvelope.fromAmplitudes(samples),
        );
    final voice = CaptureAttachment(
      media: stored,
      fileName: 'Voice note.${MediaMime.extensionFor(audio.mime)}',
      kind: Modality.audio,
      durationSec: audio.durationSec,
    );
    // One voice clip per card: a new one replaces an earlier one.
    state = state.copyWith(
      attachments: [
        for (final a in state.attachments)
          if (a.kind != Modality.audio) a,
        voice,
      ],
      amplitudes: const [],
    );
    _sendingBrainDump = wasBrainDump;
    try {
      return await submit();
    } finally {
      _sendingBrainDump = false;
    }
  }

  /// Throws the recording away (slide away, or the cancel button).
  Future<void> cancelRecording() async {
    if (!state.recording) return;
    _stopTimers();
    _samples.clear();
    state = state.copyWith(
      phase: RecordingPhase.idle,
      elapsed: Duration.zero,
      amplitudes: const [],
    );
    ref.read(hapticsProvider).cancelled();
    await ref.read(recorderServiceProvider).cancel();
  }

  // ------------------------------------------------------------------ submit

  /// Saves the capture. Returns the new card's id, or null when there was nothing to
  /// send. While recording, this stops the recording and sends it.
  Future<String?> submit() async {
    if (state.recording) return finishRecording();
    final draft = CaptureDraft(
      text: state.text,
      attachments: state.attachments,
      brainDump: _sendingBrainDump,
    );
    if (draft.isEmpty) return null;
    // Take the draft out of the field BEFORE any await, so a note typed (or submitted)
    // while this one is being committed is never cleared or sent twice.
    final previousText = textController.text;
    final previousAttachments = state.attachments;
    textController.clear();
    state = state.copyWith(text: '', attachments: const [], clearNotice: true);
    final MemoryCard card;
    try {
      card = await ref.read(cardRepositoryProvider).insertCapture(draft);
    } on Object {
      if (state.text.isEmpty && state.attachments.isEmpty) {
        textController.text = previousText;
        state = state.copyWith(text: draft.text, attachments: previousAttachments);
      }
      rethrow;
    }
    ref.read(hapticsProvider).sent();
    await _persistNow();
    // After the commit: place and weather arrive later and never block the card.
    unawaited(ref.read(contextStamperProvider).stamp(card.id));
    // The job is already in the outbox; this only tells the worker to look at it now.
    ref.read(outboxWorkerProvider).wake();
    return card.id;
  }

  // ------------------------------------------------------ draft persistence

  void _schedulePersist() {
    _persistTimer?.cancel();
    _persistTimer = Timer(draftDebounce, () => unawaited(_persistNow()));
  }

  Future<void> _persistNow() async {
    _persistTimer?.cancel();
    final settings = ref.read(settingsRepositoryProvider);
    try {
      if (state.text.isEmpty && state.attachments.isEmpty) {
        await settings.remove(SettingKeys.captureDraft);
      } else {
        await settings.set(
          SettingKeys.captureDraft,
          jsonEncode({
            'text': state.text,
            'attachments': [for (final a in state.attachments) a.toJson()],
          }),
        );
      }
    } on Object {
      // The vault may be closing; an unsaved draft is not worth a crash.
    }
  }

  Future<void> _restoreDraft() async {
    final raw = await ref.read(settingsRepositoryProvider).get(SettingKeys.captureDraft);
    if (raw == null) return;
    // Anything the user typed while this loaded wins.
    if (state.text.isNotEmpty || state.attachments.isNotEmpty) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final text = json['text'] as String? ?? '';
      final media = ref.read(mediaStoreProvider);
      final restored = <CaptureAttachment>[];
      for (final item in (json['attachments'] as List<dynamic>? ?? const [])) {
        final a = CaptureAttachment.fromJson((item as Map).cast<String, Object?>());
        if (a != null && await media.describe(a.media.id) != null) restored.add(a);
      }
      state = state.copyWith(attachments: restored);
      setText(text);
    } on Object {
      // A corrupt draft is dropped rather than shown.
    }
  }
}
