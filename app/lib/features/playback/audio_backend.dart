import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// The speaker, behind an interface so playback is tested with a fake.
abstract class AudioBackend {
  /// Loads [bytes] without changing them.
  Future<void> load(Uint8List bytes, {required String mime});

  Future<void> seek(Duration position);

  Future<void> play();

  Future<void> stop();

  /// Where playback is, a few times a second.
  Stream<Duration> get positions;

  /// Playback reached the end of the recording.
  Stream<void> get completed;

  Future<void> dispose();
}

/// `audioplayers` on every platform (web, Android, iOS). Bytes are played straight from
/// the vault, so nothing is written to disk and the original is never rewritten.
class AudioplayersBackend implements AudioBackend {
  AudioplayersBackend({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> load(Uint8List bytes, {required String mime}) =>
      _player.setSource(BytesSource(bytes, mimeType: mime));

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> play() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<Duration> get positions => _player.onPositionChanged;

  @override
  Stream<void> get completed => _player.onPlayerComplete;

  @override
  Future<void> dispose() => _player.dispose();
}
