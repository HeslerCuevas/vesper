import 'dart:js_interop';
import 'dart:typed_data';

import 'package:vesper_core/vesper_core.dart' show PeakEnvelope;
import 'package:web/web.dart' as web;

/// The envelope of [bytes] from the browser's own decoder (`AudioContext.decodeAudioData`),
/// which reads WebM/Opus, MP4/AAC, MP3, WAV and more. Null when the browser cannot decode
/// it. Only the first channel is read: a voice note is mono.
Future<Uint8List?> decodePeaks(Uint8List bytes, String mime) async {
  final context = web.AudioContext();
  try {
    // decodeAudioData detaches the buffer it is given, so it gets a copy: the stored
    // original must stay whole.
    final copy = Uint8List.fromList(bytes);
    final decoded = await context.decodeAudioData(copy.buffer.toJS).toDart;
    final channel = decoded.getChannelData(0).toDart;
    final peaks = PeakEnvelope.fromAmplitudes(channel);
    return peaks.isEmpty ? null : peaks;
  } on Object {
    return null;
  } finally {
    try {
      await context.close().toDart;
    } on Object {
      // Already closed.
    }
  }
}
