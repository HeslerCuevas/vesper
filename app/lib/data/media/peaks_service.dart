import 'dart:typed_data';

import 'package:vesper_core/vesper_core.dart';

import 'media_store.dart';
import 'peak_decoder_stub.dart' if (dart.library.js_interop) 'peak_decoder_web.dart' as platform;

/// Decodes audio [bytes] to a peak envelope, or returns null when it cannot.
typedef PeakDecoder = Future<Uint8List?> Function(Uint8List bytes, String mime);

/// The peak envelope (about 400 bytes) of a recording, computed once and kept in
/// `media.peaks` (spec 03, task 3.1).
///
/// A live recording arrives with its envelope already (downsampled from the amplitudes
/// collected while recording). For everything else this works the same on every platform:
///
/// 1. the web's own decoder (`AudioContext.decodeAudioData`) when there is one,
/// 2. a PCM WAV read directly, which is how the seeded recordings are drawn truthfully on
///    Android and in tests,
/// 3. a deterministic fallback envelope seeded by the media id, so a recording is never a
///    flat line and never changes between runs.
class PeaksService {
  PeaksService(this._media, {PeakDecoder? decoder}) : _decoder = decoder ?? platform.decodePeaks;

  final MediaStore _media;
  final PeakDecoder _decoder;

  /// The envelope of [mediaId], computed and stored on first use. Null when the media does
  /// not exist.
  Future<Uint8List?> peaksFor(String mediaId) async {
    final info = await _media.audioInfo(mediaId);
    if (info == null) return null;
    final stored = info.peaks;
    if (stored != null && stored.isNotEmpty) return stored;

    final bytes = await _media.read(mediaId);
    Uint8List? peaks;
    try {
      peaks = await _decoder(bytes, info.mime);
    } on Object {
      peaks = null;
    }
    peaks ??= PeakEnvelope.fromWav(bytes);
    if (peaks == null || peaks.isEmpty) {
      peaks = PeakEnvelope.fallback(mediaId, durationSec: info.durationSec);
    }
    await _media.setPeaks(mediaId, peaks);
    return peaks;
  }
}
