import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:record/record.dart';

import 'recording_files.dart';

/// A finished voice recording, not yet stored.
class RecordedAudio {
  const RecordedAudio({required this.bytes, required this.mime, required this.durationSec});

  final Uint8List bytes;

  /// Normalized (`audio/webm`, `audio/mp4`), never with a `;codecs=` parameter.
  final String mime;
  final double durationSec;
}

/// The microphone, behind an interface so the capture controller is tested with a fake.
abstract class RecorderService {
  /// Asks for microphone permission when needed. False when denied.
  Future<bool> ensurePermission();

  /// Starts recording. Amplitudes then arrive on [amplitudes] about every 50 ms.
  Future<void> start();

  /// Loudness in `[0, 1]` for the live waveform. Valid after [start].
  Stream<double> get amplitudes;

  /// Stops and returns the recording, or null when nothing was captured.
  Future<RecordedAudio?> stop();

  /// Stops and throws the recording away.
  Future<void> cancel();

  Future<void> dispose();
}

/// `record` package recorder: Opus in WebM on the web, AAC-LC in M4A elsewhere, 16 kHz
/// mono (speech, and small uploads).
class RecordPackageRecorder implements RecorderService {
  RecordPackageRecorder({AudioRecorder? recorder}) : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  String? _path;
  DateTime? _startedAt;
  final _amplitudes = StreamController<double>.broadcast();
  StreamSubscription<Amplitude>? _amplitudeSub;

  /// Decibels below which the bar sits at its minimum height.
  static const _floorDb = -50.0;

  @override
  Stream<double> get amplitudes => _amplitudes.stream;

  @override
  Future<bool> ensurePermission() => _recorder.hasPermission();

  @override
  Future<void> start() async {
    final path = await newRecordingPath();
    _path = path;
    final config = RecordConfig(
      encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc,
      sampleRate: 16000,
      numChannels: 1,
      bitRate: 64000,
      noiseSuppress: true,
      echoCancel: true,
    );
    await _recorder.start(config, path: path);
    _startedAt = clock.now();
    await _amplitudeSub?.cancel();
    _amplitudeSub = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 50))
        .listen(
          (a) => _amplitudes.add(((a.current - _floorDb) / -_floorDb).clamp(0.0, 1.0)),
          onError: (Object _) {},
        );
  }

  @override
  Future<RecordedAudio?> stop() async {
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    final started = _startedAt;
    final location = await _recorder.stop();
    _startedAt = null;
    _path = null;
    if (location == null || started == null) return null;
    final elapsed = clock.now().difference(started).inMilliseconds / 1000;
    final file = await readRecording(location);
    if (file.bytes.isEmpty) return null;
    return RecordedAudio(bytes: file.bytes, mime: file.mime, durationSec: elapsed);
  }

  @override
  Future<void> cancel() async {
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    final path = _path;
    await _recorder.cancel();
    _startedAt = null;
    _path = null;
    if (path != null && path.isNotEmpty) await discardRecording(path);
  }

  @override
  Future<void> dispose() async {
    await _amplitudeSub?.cancel();
    await _amplitudes.close();
    await _recorder.dispose();
  }
}
