import 'package:vesper/services/sound/sound_engine.dart';
import 'package:vesper_core/vesper_core.dart';

/// A sound engine that records instead of sounding. It behaves like the real ones: nothing
/// is "heard" while muted or before [unlock].
class FakeSoundEngine implements SoundEngine {
  FakeSoundEngine({this.unlockSucceeds = true});

  /// A browser that refuses to unlock (no gesture yet) stays locked.
  final bool unlockSucceeds;

  final List<Sfx> heard = [];
  int unlockCalls = 0;
  bool disposed = false;

  @override
  bool muted = true;

  bool _unlocked = false;

  @override
  bool get unlocked => _unlocked;

  @override
  Future<void> unlock() async {
    unlockCalls++;
    if (unlockSucceeds) _unlocked = true;
  }

  @override
  void play(Sfx sfx) {
    if (muted || !_unlocked) return;
    heard.add(sfx);
  }

  @override
  Future<void> dispose() async => disposed = true;
}
