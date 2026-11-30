import 'dart:math' as math;
import 'dart:typed_data';

/// The loudness envelope of a recording: about 400 values, one byte each, drawn as the EVP
/// waveform (spec 03, task 3.1, Requirement 7.1).
///
/// Everything here is pure Dart over plain numbers, so a live recording (its amplitude
/// samples), a PCM WAV file and the web's decoded audio all produce the same kind of
/// envelope, and the same tests run on the VM, Android and WASM.
///
/// A peak is `0` (silence) to `255` (the loudest moment of the clip): the envelope is
/// normalized, so a quiet recording still fills its waveform.
abstract final class PeakEnvelope {
  /// How many peaks a recording is reduced to.
  static const int targetCount = 400;

  /// Reduces loudness [samples] to at most [count] normalized peaks.
  ///
  /// [samples] are values in any non-negative range (the recorder's `[0, 1]` loudness, or
  /// absolute PCM). Each peak is the loudest sample of its bin, so a short word never
  /// vanishes. With fewer samples than [count] there is one peak per sample: nothing is
  /// invented. Silence stays silence.
  static Uint8List fromAmplitudes(Iterable<num> samples, {int count = targetCount}) {
    final values = samples is List<num> ? samples : samples.toList(growable: false);
    final n = values.length;
    if (n == 0 || count <= 0) return Uint8List(0);
    final bins = math.min(count, n);
    final loudest = List<double>.filled(bins, 0);
    var top = 0.0;
    for (var i = 0; i < n; i++) {
      final v = values[i].abs().toDouble();
      if (v.isNaN) continue;
      final bin = math.min(bins - 1, i * bins ~/ n);
      if (v > loudest[bin]) loudest[bin] = v;
      if (v > top) top = v;
    }
    final out = Uint8List(bins);
    if (top <= 0) return out;
    for (var i = 0; i < bins; i++) {
      out[i] = (loudest[i] / top * 255).round().clamp(0, 255);
    }
    return out;
  }

  /// The envelope of a RIFF/WAVE file holding 8, 16, 24 or 32 bit integer PCM, or 32 bit
  /// float, any number of channels (the loudest channel wins), or null when [bytes] is
  /// anything else. This is how seeded WAV recordings and WAV imports get a true waveform
  /// without a platform decoder.
  static Uint8List? fromWav(Uint8List bytes, {int count = targetCount}) {
    if (bytes.length < 44) return null;
    final data = ByteData.sublistView(bytes);
    String tag(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
    if (tag(0) != 'RIFF' || tag(8) != 'WAVE') return null;

    int? format;
    int? channels;
    int? bits;
    int? dataStart;
    int? dataLength;
    var at = 12;
    while (at + 8 <= bytes.length) {
      final id = tag(at);
      final size = data.getUint32(at + 4, Endian.little);
      final body = at + 8;
      if (id == 'fmt ' && body + 16 <= bytes.length) {
        format = data.getUint16(body, Endian.little);
        channels = data.getUint16(body + 2, Endian.little);
        bits = data.getUint16(body + 14, Endian.little);
        // WAVE_FORMAT_EXTENSIBLE keeps the real format in its sub-format field.
        if (format == 0xFFFE && size >= 26 && body + 26 <= bytes.length) {
          format = data.getUint16(body + 24, Endian.little);
        }
      } else if (id == 'data') {
        dataStart = body;
        dataLength = math.min(size, bytes.length - body);
        break;
      }
      at = body + size + (size.isOdd ? 1 : 0);
    }
    if (format == null || channels == null || bits == null) return null;
    if (dataStart == null || dataLength == null || channels < 1) return null;

    final bytesPer = bits ~/ 8;
    final isFloat = format == 3 && bits == 32;
    final isInt = format == 1 && (bits == 8 || bits == 16 || bits == 24 || bits == 32);
    if (!isFloat && !isInt) return null;
    final frame = bytesPer * channels;
    final frames = dataLength ~/ frame;
    if (frames == 0) return Uint8List(0);

    double sample(int offset) {
      switch (bits) {
        case 8:
          return (data.getUint8(offset) - 128) / 128;
        case 16:
          return data.getInt16(offset, Endian.little) / 32768;
        case 24:
          final v =
              data.getUint8(offset) |
              (data.getUint8(offset + 1) << 8) |
              (data.getUint8(offset + 2) << 16);
          return (v >= 0x800000 ? v - 0x1000000 : v) / 8388608;
        default:
          return isFloat
              ? data.getFloat32(offset, Endian.little)
              : data.getInt32(offset, Endian.little) / 2147483648;
      }
    }

    // One loudness value per frame (the loudest channel), then the usual reduction.
    final bins = math.min(count, frames);
    final loudest = List<double>.filled(bins, 0);
    var top = 0.0;
    for (var f = 0; f < frames; f++) {
      var v = 0.0;
      for (var c = 0; c < channels; c++) {
        final s = sample(dataStart + f * frame + c * bytesPer).abs();
        if (s > v) v = s;
      }
      final bin = math.min(bins - 1, f * bins ~/ frames);
      if (v > loudest[bin]) loudest[bin] = v;
      if (v > top) top = v;
    }
    final out = Uint8List(bins);
    if (top <= 0) return out;
    for (var i = 0; i < bins; i++) {
      out[i] = (loudest[i] / top * 255).round().clamp(0, 255);
    }
    return out;
  }

  /// A plausible, deterministic envelope for audio nothing could decode: the same [seed]
  /// and [durationSec] always give the same bytes on every platform. It looks like speech
  /// (phrases with pauses) so a card is never drawn as a flat line.
  static Uint8List fallback(String seed, {double? durationSec, int count = targetCount}) {
    // Roughly eight peaks a second, so a short clip is not drawn from 400 invented values.
    final seconds = durationSec ?? 50;
    final n = (seconds * 8).round().clamp(24, count);
    // FNV-1a seeds a 32-bit linear congruential generator. Every product stays under 2^53,
    // so the arithmetic is exact in JavaScript doubles too and the sequence is identical on
    // the VM, Android and the web (a plain * 0x01000193 would overflow 2^53 there).
    const modulus = 0x100000000;
    var state = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      final h = state ^ (unit & 0xffff);
      // h * 0x01000193 = h * 0x193 + h * 2^24, and h * 2^24 mod 2^32 only needs h's low byte.
      state = (h * 0x193 + (h % 256) * 0x1000000) % modulus;
    }
    double next() {
      state = (state * 1664525 + 1013904223) % modulus;
      return state / modulus;
    }

    final phase = next() * math.pi * 2;
    final period = 18 + next() * 14;
    final out = Uint8List(n);
    var level = 0.5;
    for (var i = 0; i < n; i++) {
      // Slow phrasing, a little jitter, and rests between phrases.
      final phrase = 0.5 + 0.5 * math.sin(phase + i / period * math.pi * 2);
      level = level * 0.55 + next() * 0.45;
      final v = phrase > 0.18 ? (0.25 + 0.75 * level) * (0.35 + 0.65 * phrase) : 0.06 * level;
      out[i] = (v * 255).round().clamp(0, 255);
    }
    return _normalized(out);
  }

  static Uint8List _normalized(Uint8List peaks) {
    var top = 0;
    for (final p in peaks) {
      if (p > top) top = p;
    }
    if (top == 0 || top == 255) return peaks;
    return Uint8List.fromList([for (final p in peaks) (p / top * 255).round().clamp(0, 255)]);
  }

  /// [peaks] as loudness in `[0, 1]`, for drawing.
  static List<double> toUnit(Uint8List peaks) => [for (final p in peaks) p / 255];

  /// The part of a recording's [peaks] that plays between [startSec] and [endSec]: how a
  /// Brain Dump child draws only its slice of the master's envelope. [totalSec] is the
  /// length the whole envelope covers. Always at least one peak when [peaks] has any.
  static List<double> slice(
    List<double> peaks, {
    required double startSec,
    required double endSec,
    required double totalSec,
  }) {
    if (peaks.isEmpty || totalSec <= 0) return peaks;
    final n = peaks.length;
    final from = (startSec / totalSec * n).floor().clamp(0, n - 1);
    final to = (endSec / totalSec * n).ceil().clamp(from + 1, n);
    return peaks.sublist(from, to);
  }
}
