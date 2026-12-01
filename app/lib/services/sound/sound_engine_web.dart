import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:vesper_core/vesper_core.dart';
import 'package:web/web.dart' as web;

import 'sound_engine.dart';

/// Web Audio through `package:web` (spec 06, task 2.2).
SoundEngine createPlatformSoundEngine() => WebSoundEngine();

/// Plays the synthesized PCM from `AudioBuffer`s. A browser keeps an `AudioContext` that was
/// made before a user gesture suspended, so the context is created in [unlock], which the
/// app calls from the first pointer or key press (and from the sound toggle).
class WebSoundEngine implements SoundEngine {
  web.AudioContext? _context;
  final Map<Sfx, web.AudioBuffer> _buffers = {};

  @override
  bool muted = true;

  @override
  bool get unlocked => _context?.state == 'running' && _buffers.isNotEmpty;

  @override
  Future<void> unlock() async {
    try {
      final context = _context ??= web.AudioContext();
      if (context.state == 'suspended') await context.resume().toDart;
      if (_buffers.isEmpty) {
        for (final sfx in Sfx.values) {
          _buffers[sfx] = _toBuffer(context, SoundBank.pcm(sfx));
        }
      }
    } catch (_) {
      // No Web Audio here, or the browser refused (a headless run, a locked-down profile).
      // The app stays silent and `unlocked` stays false, so the next gesture tries again.
    }
  }

  static web.AudioBuffer _toBuffer(web.AudioContext context, Float32List pcm) {
    final buffer = context.createBuffer(1, pcm.length, Synth.sampleRate);
    buffer.copyToChannel(pcm.toJS, 0);
    return buffer;
  }

  @override
  void play(Sfx sfx) {
    if (muted) return;
    try {
      final context = _context;
      final buffer = _buffers[sfx];
      if (context == null || buffer == null) return;
      if (context.state != 'running') {
        // Suspended again (a background tab, a sleeping device). Wake it and play when it is up.
        unawaited(
          context.resume().toDart.then((_) => _start(context, buffer)).catchError((Object _) {}),
        );
        return;
      }
      _start(context, buffer);
    } catch (_) {
      // Never let a sound break the interface.
    }
  }

  void _start(web.AudioContext context, web.AudioBuffer buffer) {
    if (muted || context.state != 'running') return;
    final source = context.createBufferSource()..buffer = buffer;
    final gain = context.createGain()..gain.value = 1;
    source.connect(gain);
    gain.connect(context.destination);
    source.onended = ((web.Event _) {
      source.disconnect();
      gain.disconnect();
    }).toJS;
    source.start();
  }

  @override
  Future<void> dispose() async {
    try {
      await _context?.close().toDart;
    } catch (_) {
      // Already closed.
    }
    _context = null;
    _buffers.clear();
  }
}
