import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../inspection/inspection_actions.dart';
import 'audio_backend.dart';
import 'playable_source.dart';
import 'slice_window.dart';

/// Which card is loaded in the player, whether it is playing, and where it is.
@immutable
class PlaybackState {
  const PlaybackState({
    this.cardId,
    this.playing = false,
    this.position = Duration.zero,
    this.length,
    this.origin = Duration.zero,
    this.failedCardId,
  });

  /// The card whose clip is loaded, or null when nothing is.
  final String? cardId;
  final bool playing;

  /// Where playback is within the card's own playable part.
  final Duration position;

  /// How long the card's playable part is, when known.
  final Duration? length;

  /// Where the playable part starts on the recording's own timeline: zero for a whole
  /// recording, the slice start for a Brain Dump child.
  final Duration origin;

  /// A card whose recording could not be played here. It keeps its waveform and can still be
  /// downloaded.
  final String? failedCardId;

  bool isActive(String id) => cardId == id;
  bool isPlaying(String id) => cardId == id && playing;

  /// `[0, 1]` through the playable part of [id]; zero when it is not the loaded card.
  double progressOf(String id) {
    final total = length;
    if (cardId != id || total == null || total <= Duration.zero) return 0;
    return (position.inMicroseconds / total.inMicroseconds).clamp(0.0, 1.0);
  }

  /// Where [id] is on the recording's own timeline in seconds (the same timeline as
  /// `TranscriptSegment.startSec` and `AudioSlice`), or null when it is not the loaded card.
  double? secondsOf(String id) =>
      cardId == id ? (origin + position).inMicroseconds / Duration.microsecondsPerSecond : null;

  @override
  bool operator ==(Object other) =>
      other is PlaybackState &&
      other.cardId == cardId &&
      other.playing == playing &&
      other.position == position &&
      other.length == length &&
      other.origin == origin &&
      other.failedCardId == failedCardId;

  @override
  int get hashCode => Object.hash(cardId, playing, position, length, origin, failedCardId);
}

/// The speaker. Overridden in tests with a fake.
final audioBackendProvider = Provider<AudioBackend>((ref) {
  final backend = JustAudioBackend();
  ref.onDispose(backend.dispose);
  return backend;
});

final audioPlayerProvider = NotifierProvider<AudioPlayerService, PlaybackState>(
  AudioPlayerService.new,
);

/// The voice clip a card plays, or null when it has none.
RawInput? voiceInputOf(MemoryCard card) =>
    card.rawInputs.where((r) => r.kind == Modality.audio && r.mediaId != null).firstOrNull;

/// The one audio player of the app (spec 03, task 3.2): `just_audio`, one clip at a time.
///
/// A Brain Dump child plays only its `{startSec, endSec}` of the master recording, which is
/// stored unmodified (GR-04); the master is never cut. Starting another clip stops the first.
/// Every time this class takes is on the recording's own timeline, the same one transcript
/// segments and slices use.
class AudioPlayerService extends Notifier<PlaybackState> {
  StreamSubscription<Duration>? _positions;
  StreamSubscription<void>? _completed;
  PlayableHandle? _handle;
  SliceWindow _window = const SliceWindow.whole();
  int _run = 0;

  @override
  PlaybackState build() {
    ref.onDispose(() {
      _run++;
      _positions?.cancel();
      _completed?.cancel();
      _handle?.dispose();
    });
    return const PlaybackState();
  }

  /// Plays [card]'s clip from its start, pauses it while it plays, or resumes it while it
  /// is paused.
  Future<void> toggle(MemoryCard card) async {
    if (state.isActive(card.id) && state.failedCardId == null) {
      if (state.playing) return pause();
      return _resume();
    }
    return _start(card, Duration.zero);
  }

  /// Plays [card] from [seconds] on the recording's own timeline, clamped to the part the
  /// card plays. This is how a tap on the waveform, a segment or a transcript line plays.
  Future<void> playFrom(MemoryCard card, double seconds) async {
    final window = SliceWindow.fromSlice(card.audioSlice);
    final from = window.start;
    final at = Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round());
    var offset = at - from;
    final length = window.length;
    if (offset < Duration.zero) offset = Duration.zero;
    if (length != null && offset >= length) offset = length - const Duration(milliseconds: 50);
    if (offset < Duration.zero) offset = Duration.zero;

    if (state.isActive(card.id) && state.failedCardId == null) {
      await ref.read(audioBackendProvider).seek(offset);
      state = PlaybackState(
        cardId: card.id,
        playing: true,
        position: offset,
        length: state.length,
        origin: state.origin,
      );
      await ref.read(audioBackendProvider).play();
      return;
    }
    return _start(card, offset);
  }

  /// Plays [card] from [fraction] (`[0, 1]`) of the way through its playable part (a tap on
  /// the waveform). Does nothing when the length is not known.
  Future<void> seekFraction(MemoryCard card, double fraction) async {
    final length = playableSeconds(card);
    if (length == null) return;
    final window = SliceWindow.fromSlice(card.audioSlice);
    final start = window.start.inMicroseconds / Duration.microsecondsPerSecond;
    return playFrom(card, start + fraction.clamp(0.0, 1.0) * length);
  }

  /// Opens card [cardId] in the inspection view and plays it from [seconds] once its source
  /// is ready. Search hits use this (spec 04); [seconds] is on the recording's own timeline.
  Future<void> openAt(String cardId, double seconds) async {
    final card = await ref.read(cardRepositoryProvider).get(cardId);
    if (card == null) return;
    ref.read(inspectionActionsProvider).openById(cardId);
    await playFrom(card, seconds);
  }

  Future<void> pause() async {
    if (state.cardId == null) return;
    await ref.read(audioBackendProvider).pause();
    state = PlaybackState(
      cardId: state.cardId,
      position: state.position,
      length: state.length,
      origin: state.origin,
    );
  }

  Future<void> _resume() async {
    await ref.read(audioBackendProvider).play();
    state = PlaybackState(
      cardId: state.cardId,
      playing: true,
      position: state.position,
      length: state.length,
      origin: state.origin,
    );
  }

  Future<void> stop() async {
    _run++;
    await _release();
    state = const PlaybackState();
  }

  /// How long the playable part of [card] is in seconds: its slice, else its recording.
  static double? playableSeconds(MemoryCard card) {
    final slice = card.audioSlice;
    if (slice != null) return slice.endSec - slice.startSec;
    return voiceInputOf(card)?.durationSec;
  }

  Future<void> _start(MemoryCard card, Duration offset) async {
    final voice = voiceInputOf(card);
    if (voice == null) return;
    final run = ++_run;
    await _release();
    final backend = ref.read(audioBackendProvider);
    final slice = card.audioSlice;
    final window = SliceWindow.fromSlice(slice);
    // Show the control as playing at once; a failure puts it back.
    state = PlaybackState(cardId: card.id, playing: true, position: offset, origin: window.start);
    try {
      final handle = await ref
          .read(playableResolverProvider)
          .resolve(ref.read(mediaStoreProvider), voice.mediaId!, voice.mime ?? 'audio/webm');
      if (run != _run) {
        handle.dispose();
        return;
      }
      _handle = handle;
      final loaded = await backend.load(
        PlayableAudio(
          uri: handle.uri,
          clipStart: slice == null ? null : window.start,
          clipEnd: slice == null ? null : window.end,
        ),
      );
      if (run != _run) return;
      final fromRecording = voice.durationSec == null
          ? null
          : Duration(microseconds: (voice.durationSec! * Duration.microsecondsPerSecond).round());
      final length = window.length ?? loaded ?? fromRecording;
      _window = window;
      _positions = backend.positions.listen((p) => _onPosition(p, run));
      _completed = backend.completed.listen((_) {
        if (run == _run) unawaited(stop());
      });
      if (offset > Duration.zero) await backend.seek(offset);
      if (run != _run) return;
      state = PlaybackState(
        cardId: card.id,
        playing: true,
        position: offset,
        length: length,
        origin: window.start,
      );
      await backend.play();
    } on Object {
      // A recording that cannot be decoded is not worth an error dialog: its waveform stays
      // and the original can still be downloaded.
      if (run == _run) {
        await _release();
        state = PlaybackState(failedCardId: card.id);
      }
    }
  }

  void _onPosition(Duration position, int run) {
    if (run != _run || state.cardId == null) return;
    final length = state.length;
    // A guard beside the player's own clip end: some platforms report a clip's end late.
    if (_window.end != null &&
        length != null &&
        position >= length - const Duration(milliseconds: 20)) {
      unawaited(stop());
      return;
    }
    state = PlaybackState(
      cardId: state.cardId,
      playing: state.playing,
      position: position,
      length: length,
      origin: state.origin,
    );
  }

  Future<void> _release() async {
    await _positions?.cancel();
    await _completed?.cancel();
    _positions = null;
    _completed = null;
    _handle?.dispose();
    _handle = null;
    if (state.cardId != null) {
      try {
        await ref.read(audioBackendProvider).stop();
      } on Object {
        // Already stopped.
      }
    }
  }
}
