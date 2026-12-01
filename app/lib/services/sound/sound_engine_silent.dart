import 'package:vesper_core/vesper_core.dart';

import 'sound_engine.dart';

/// The engine for a platform with neither Web Audio nor `dart:io`. It makes no sound.
SoundEngine createPlatformSoundEngine() => SilentSoundEngine();

class SilentSoundEngine implements SoundEngine {
  @override
  bool muted = true;

  @override
  bool get unlocked => false;

  @override
  Future<void> unlock() async {}

  @override
  void play(Sfx sfx) {}

  @override
  Future<void> dispose() async {}
}
