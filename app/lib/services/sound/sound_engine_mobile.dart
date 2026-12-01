// `StreamAudioSource` is marked experimental by just_audio, and it is the only way to play
// bytes from memory without a temporary file. The version is pinned by pubspec.lock.
// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:typed_data';

import 'package:just_audio/just_audio.dart';
import 'package:vesper_core/vesper_core.dart';

import 'sound_engine.dart';

/// Generated PCM played with `just_audio` (spec 06, task 2.2): Android, iOS and the Dart VM.
SoundEngine createPlatformSoundEngine() => MobileSoundEngine();

/// Each sound is encoded to a WAV once and served from memory to a small pool of players,
/// so a sound that fires twice in a row overlaps itself instead of cutting off.
///
/// Nothing touches the platform while sound is muted: the players are built the first time
/// sound is turned on, so a muted app (and every widget test) never loads the plugin.
class MobileSoundEngine implements SoundEngine {
  /// Players per sound.
  static const int poolSize = 2;

  final Map<Sfx, List<AudioPlayer>> _pool = {};
  final Map<Sfx, int> _turn = {};
  final List<AudioPlayer> _building = [];
  Future<void>? _loading;
  bool _failed = false;
  bool _muted = true;
  bool _disposed = false;

  @override
  bool get muted => _muted;

  @override
  set muted(bool value) {
    _muted = value;
    // Warm the players up the moment sound is switched on, so the first sound is not late.
    if (!value) unawaited(unlock());
  }

  @override
  bool get unlocked => _pool.length == Sfx.values.length;

  @override
  Future<void> unlock() {
    // A muted app builds no players. The first unmute does (see `muted`).
    if (_muted || _disposed || _failed) return Future.value();
    return _loading ??= _load();
  }

  /// Builds the players inside a guarded zone: `just_audio` reports a missing plugin from
  /// futures it starts itself, which no `try` around our own awaits can catch.
  Future<void> _load() {
    final done = Completer<void>();
    runZonedGuarded(
      () async {
        await _build();
        if (!done.isCompleted) done.complete();
      },
      (Object error, StackTrace stack) {
        _giveUp();
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// A failed load (no audio plugin, no output device) leaves no half-built pool behind and is
  /// not retried: the app stays silent.
  void _giveUp() {
    final players = [for (final list in _pool.values) ...list, ..._building];
    _pool.clear();
    _building.clear();
    _failed = true;
    for (final p in players) {
      unawaited(p.dispose().catchError((Object _) {}));
    }
  }

  Future<void> _build() async {
    final built = <Sfx, List<AudioPlayer>>{};
    try {
      for (final sfx in Sfx.values) {
        final wav = Wav.encode16(SoundBank.pcm(sfx));
        final players = [for (var i = 0; i < poolSize; i++) AudioPlayer()];
        _building.addAll(players);
        built[sfx] = players;
        await Future.wait([for (final p in players) p.setAudioSource(_WavSource(wav))]);
      }
      if (_disposed) throw StateError('disposed while loading');
      _pool.addAll(built);
      _building.clear();
    } catch (_) {
      _giveUp();
    }
  }

  @override
  void play(Sfx sfx) {
    if (_muted || _disposed) return;
    final players = _pool[sfx];
    if (players == null) {
      unawaited(unlock());
      return;
    }
    final index = (_turn[sfx] ?? 0) % players.length;
    _turn[sfx] = index + 1;
    final player = players[index];
    unawaited(() async {
      try {
        await player.seek(Duration.zero);
        unawaited(player.play().catchError((Object _) {}));
      } catch (_) {
        // A player that failed stays quiet.
      }
    }());
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    final players = [for (final list in _pool.values) ...list];
    _pool.clear();
    for (final p in players) {
      try {
        await p.dispose();
      } catch (_) {
        // Already gone.
      }
    }
  }
}

/// A WAV file served from memory to `just_audio`.
class _WavSource extends StreamAudioSource {
  _WavSource(this._bytes);

  final Uint8List _bytes;

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final from = start ?? 0;
    final to = end ?? _bytes.length;
    return StreamAudioResponse(
      sourceLength: _bytes.length,
      contentLength: to - from,
      offset: from,
      stream: Stream.value(_bytes.sublist(from, to)),
      contentType: 'audio/wav',
    );
  }
}
