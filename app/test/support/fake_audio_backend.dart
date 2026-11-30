import 'dart:async';

import 'package:vesper/features/playback/audio_backend.dart';

/// A speaker a test can watch and drive. It records every call as a short string and lets
/// the test push positions and the end of the clip.
class FakeAudioBackend implements AudioBackend {
  final calls = <String>[];
  final positionsController = StreamController<Duration>.broadcast();
  final completedController = StreamController<void>.broadcast();

  /// The audio last loaded.
  PlayableAudio? loaded;

  /// What [load] reports as the playable length.
  Duration? duration;

  /// Makes the next [load] fail, like a recording the platform cannot decode.
  bool failLoad = false;

  @override
  Future<Duration?> load(PlayableAudio audio) async {
    calls.add('load');
    if (failLoad) throw StateError('cannot decode');
    loaded = audio;
    return duration;
  }

  @override
  Future<void> seek(Duration position) async => calls.add('seek:${position.inMilliseconds}');

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Stream<Duration> get positions => positionsController.stream;

  @override
  Stream<void> get completed => completedController.stream;

  @override
  Future<void> dispose() async {}
}
