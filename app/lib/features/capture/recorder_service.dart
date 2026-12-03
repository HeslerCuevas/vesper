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

/// The recorder could not start or stop. [message] is a plain sentence for the person.
class RecorderException implements Exception {
  const RecorderException(this.message);

  final String message;

  @override
  String toString() => message;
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
  // On Android this shows the system microphone prompt the first time (`request: true`), and it
  // runs before `start` so the recorder never starts without the permission.
  Future<bool> ensurePermission() => _recorder.hasPermission(request: true);

  @override
  Future<void> start() async {
    final String path;
    try {
      // The web has no path (the browser keeps the clip); Android and iOS need a writable one
      // ending in .m4a, in the temporary directory.
      path = await newRecordingPath();
    } on Object {
      throw const RecorderException('Vesper could not find a place to save the recording.');
    }
    _path = path;
    final config = RecordConfig(
      encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc,
      sampleRate: 16000,
      numChannels: 1,
      bitRate: 64000,
      noiseSuppress: true,
      echoCancel: true,
    );
    try {
      await _recorder.start(config, path: path);
    } on Object {
      _path = null;
      throw const RecorderException(
        'The recording could not start. Check the microphone and try again.',
      );
    }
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
