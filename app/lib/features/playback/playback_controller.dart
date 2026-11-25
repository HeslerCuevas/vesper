import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import 'audio_backend.dart';
import 'slice_window.dart';

/// Which card is playing, and how far through its window it is.
@immutable
class PlaybackState {
  const PlaybackState({this.cardId, this.progress = 0});

  /// The card whose audio is playing, or null when nothing is.
  final String? cardId;

  /// `[0, 1]` through the card's window. Zero for a whole recording of unknown length.
  final double progress;

  bool isPlaying(String id) => cardId == id;
}

/// The speaker. Overridden in tests with a fake.
final audioBackendProvider = Provider<AudioBackend>((ref) {
  final backend = AudioplayersBackend();
  ref.onDispose(backend.dispose);
  return backend;
});

final playbackControllerProvider = NotifierProvider<PlaybackController, PlaybackState>(
  PlaybackController.new,
);

/// The voice clip a card plays, or null when it has none.
RawInput? voiceInputOf(MemoryCard card) =>
    card.rawInputs.where((r) => r.kind == Modality.audio && r.mediaId != null).firstOrNull;

/// Plays a card's voice note. A Brain Dump child plays only its `{startSec, endSec}` of
/// the master recording, which is stored unmodified (spec 02 task 8.2, Requirement 5.4).
/// One clip plays at a time: starting another stops the first.
class PlaybackController extends Notifier<PlaybackState> {
  StreamSubscription<Duration>? _positions;
  StreamSubscription<void>? _completed;
  Timer? _stopTimer;
  SliceWindow _window = const SliceWindow.whole();
  int _run = 0;

  @override
  PlaybackState build() {
    ref.onDispose(() {
      _run++;
      _stopTimer?.cancel();
      _positions?.cancel();
      _completed?.cancel();
    });
    return const PlaybackState();
  }

  /// Plays [card]'s clip, or stops it when it is already playing.
  Future<void> toggle(MemoryCard card) async {
    if (state.isPlaying(card.id)) return stop();
    final voice = voiceInputOf(card);
    if (voice == null) return;
    final run = ++_run;
    await _release();
    final backend = ref.read(audioBackendProvider);
    final window = SliceWindow.fromSlice(card.audioSlice);
    try {
      final bytes = await ref.read(mediaStoreProvider).read(voice.mediaId!);
      if (run != _run) return;
      await backend.load(bytes, mime: voice.mime ?? 'audio/webm');
      if (run != _run) return;
      await backend.seek(window.start);
      _window = window;
      _positions = backend.positions.listen(_onPosition);
      _completed = backend.completed.listen((_) => unawaited(stop()));
      state = PlaybackState(cardId: card.id);
      await backend.play();
      // A clock guard in addition to position callbacks, which some platforms deliver
      // only about once a second.
      final length = window.length;
      if (length != null && length > Duration.zero) {
        _stopTimer = Timer(length, () => unawaited(stop()));
      }
    } on Object {
      // A missing or undecodable clip is not worth an error dialog.
      if (run == _run) await stop();
    }
  }

  void _onPosition(Duration position) {
    if (state.cardId == null) return;
    if (_window.isPast(position)) {
      unawaited(stop());
      return;
    }
    state = PlaybackState(cardId: state.cardId, progress: _window.progress(position));
  }

  Future<void> stop() async {
    _run++;
    await _release();
    state = const PlaybackState();
  }

  Future<void> _release() async {
    _stopTimer?.cancel();
    _stopTimer = null;
    await _positions?.cancel();
    await _completed?.cancel();
    _positions = null;
    _completed = null;
    if (state.cardId != null) {
      try {
        await ref.read(audioBackendProvider).stop();
      } on Object {
        // Already stopped.
      }
    }
  }
}
