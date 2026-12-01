import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sound_engine.dart';

/// Unlocks audio on the first user gesture (spec 06, Requirement 2.2): a browser lets a page
/// make sound only after a pointer or key press. The first pointer release or key press
/// anywhere in the app calls [SoundEngine.unlock], and it keeps trying on later gestures
/// until the engine reports it is unlocked (a first press the browser did not count, for
/// example). It only listens: no press is consumed.
class SoundUnlockScope extends ConsumerStatefulWidget {
  const SoundUnlockScope({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SoundUnlockScope> createState() => _SoundUnlockScopeState();
}

class _SoundUnlockScopeState extends ConsumerState<SoundUnlockScope> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent) _unlock();
    return false; // never consume: the key still reaches the app
  }

  void _unlock() {
    final engine = ref.read(soundEngineProvider);
    if (!engine.unlocked) unawaited(engine.unlock());
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerUp: (_) => _unlock(),
    child: widget.child,
  );
}
