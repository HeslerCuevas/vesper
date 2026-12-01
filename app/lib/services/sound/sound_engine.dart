import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import 'sound_engine_silent.dart'
    if (dart.library.js_interop) 'sound_engine_web.dart'
    if (dart.library.io) 'sound_engine_mobile.dart'
    as platform;

/// Plays the three procedural sounds (spec 06, Requirement 2): one interface over Web Audio
/// in a browser and over generated WAV playback on Android and iOS.
///
/// The platform code sits behind conditional imports, so `flutter test` on the Dart VM and
/// `flutter build web --wasm` each compile only their own half. Every method is safe to call
/// anywhere: a browser that refuses audio, a missing plugin or a headless test only means
/// silence, never an exception.
abstract interface class SoundEngine {
  /// Whether sounds are held back. Starts `true`: sound is off until the person turns it on.
  bool get muted;
  set muted(bool value);

  /// Whether the platform has let the app make sound. A browser only does after a user
  /// gesture, so this stays `false` until [unlock] runs inside one.
  bool get unlocked;

  /// Prepares audio. Call it from a user gesture: the browser's autoplay policy needs one.
  /// Calling it again is harmless.
  Future<void> unlock();

  /// Plays [sfx] now, unless [muted] or not [unlocked]. Never throws.
  void play(Sfx sfx);

  Future<void> dispose();
}

/// The synthesized PCM of every sound, rendered once on first use.
abstract final class SoundBank {
  static final Map<Sfx, Float32List> _pcm = {};

  static Float32List pcm(Sfx sfx) => _pcm.putIfAbsent(sfx, () => Synth.render(sfx));
}

/// Builds the engine of this platform. Tests replace it with a fake.
final soundEngineFactoryProvider = Provider<SoundEngine Function()>(
  (ref) => platform.createPlatformSoundEngine,
);

/// The engine of this platform. It follows the Sound setting: muted until `audioOn`.
final soundEngineProvider = Provider<SoundEngine>((ref) {
  final engine = ref.watch(soundEngineFactoryProvider)();
  engine.muted = !ref.read(settingsProvider).audioOn;
  ref.listen<bool>(settingsProvider.select((s) => s.audioOn), (_, on) => engine.muted = !on);
  ref.onDispose(engine.dispose);
  return engine;
});
