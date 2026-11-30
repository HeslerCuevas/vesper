import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// What to play: an address the player can open, and the part of it that counts.
///
/// A Brain Dump child plays only its slice of the master recording, which is stored
/// unmodified (GR-04). [clipStart] and [clipEnd] say which part; positions the backend
/// reports then run from zero at [clipStart].
class PlayableAudio {
  const PlayableAudio({required this.uri, this.clipStart, this.clipEnd});

  final Uri uri;
  final Duration? clipStart;
  final Duration? clipEnd;

  bool get isClipped => clipStart != null || clipEnd != null;
}

/// The speaker, behind an interface so playback is tested with a fake.
abstract class AudioBackend {
  /// Loads [audio] and returns how long the playable part is, when the platform knows.
  Future<Duration?> load(PlayableAudio audio);

  /// Moves to [position], counted from the start of the playable part.
  Future<void> seek(Duration position);

  /// Starts playing. Returns once it has started, not when it ends.
  Future<void> play();

  Future<void> pause();

  Future<void> stop();

  /// Where playback is within the playable part, a few times a second while playing.
  Stream<Duration> get positions;

  /// Playback reached the end of the playable part.
  Stream<void> get completed;

  Future<void> dispose();
}

/// `just_audio` on every platform (web, Android, iOS): the only playback engine in the app.
///
/// A Brain Dump slice is a `ClippingAudioSource` over the whole recording, so the player
/// itself stops at the slice end and reports positions from zero.
class JustAudioBackend implements AudioBackend {
  JustAudioBackend({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<Duration?> load(PlayableAudio audio) {
    final source = AudioSource.uri(audio.uri);
    return _player.setAudioSource(
      audio.isClipped
          ? ClippingAudioSource(child: source, start: audio.clipStart, end: audio.clipEnd)
          : source,
    );
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> play() async {
    // `play()` completes when playback ends or pauses, so it is not awaited here.
    unawaited(_player.play().catchError((Object _) {}));
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<Duration> get positions => _player.createPositionStream(
    minPeriod: const Duration(milliseconds: 40),
    maxPeriod: const Duration(milliseconds: 120),
  );

  @override
  Stream<void> get completed =>
      _player.processingStateStream.where((s) => s == ProcessingState.completed);

  @override
  Future<void> dispose() => _player.dispose();
}
