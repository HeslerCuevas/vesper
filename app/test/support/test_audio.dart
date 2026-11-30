import 'dart:typed_data';

/// A 16-bit mono PCM WAV of [samples], for tests that need a recording whose loudness is
/// known (the peak envelope reads it directly).
Uint8List wavBytes(List<int> samples, {int rate = 16000}) {
  final dataLength = samples.length * 2;
  final out = ByteData(44 + dataLength);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      out.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  out.setUint32(4, 36 + dataLength, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  out.setUint32(16, 16, Endian.little);
  out.setUint16(20, 1, Endian.little);
  out.setUint16(22, 1, Endian.little);
  out.setUint32(24, rate, Endian.little);
  out.setUint32(28, rate * 2, Endian.little);
  out.setUint16(32, 2, Endian.little);
  out.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  out.setUint32(40, dataLength, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    out.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  return out.buffer.asUint8List();
}

/// A recording that is quiet except for a loud burst at [burstAt] (a fraction of its
/// length), so the envelope's loudest peak is at a known place.
Uint8List burstWav({int frames = 8000, double burstAt = 0.5}) => wavBytes([
  for (var i = 0; i < frames; i++)
    (i >= (frames * burstAt).floor() && i < (frames * burstAt).floor() + frames ~/ 100)
        ? 30000
        : 800,
]);
