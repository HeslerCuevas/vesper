import 'dart:math' as math;
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// A mono or stereo 16-bit PCM WAV with the given interleaved samples.
Uint8List wav(List<int> samples, {int channels = 1, int rate = 16000, int bits = 16}) {
  final bytesPer = bits ~/ 8;
  final dataLength = samples.length * bytesPer;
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
  out.setUint16(22, channels, Endian.little);
  out.setUint32(24, rate, Endian.little);
  out.setUint32(28, rate * channels * bytesPer, Endian.little);
  out.setUint16(32, channels * bytesPer, Endian.little);
  out.setUint16(34, bits, Endian.little);
  tag(36, 'data');
  out.setUint32(40, dataLength, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    if (bits == 16) {
      out.setInt16(44 + i * 2, samples[i], Endian.little);
    } else {
      out.setUint8(44 + i, samples[i]);
    }
  }
  return out.buffer.asUint8List();
}

void main() {
  group('fromAmplitudes', () {
    test('about 400 normalized peaks from a long recording, the loudest at 255', () {
      // 10 minutes of 50 ms amplitude samples.
      final samples = [for (var i = 0; i < 12000; i++) 0.2 + 0.6 * ((i * 37) % 100) / 100];
      final peaks = PeakEnvelope.fromAmplitudes(samples);
      expect(peaks, hasLength(PeakEnvelope.targetCount));
      expect(peaks.reduce(math.max), 255);
      expect(peaks.every((p) => p >= 0 && p <= 255), isTrue);
    });

    test('a short recording keeps one peak per sample and invents nothing', () {
      final peaks = PeakEnvelope.fromAmplitudes([0.1, 0.5, 0.25]);
      expect(peaks, [51, 255, 128]);
    });

    test('a short loud word is not lost when the recording is long', () {
      final samples = List<double>.filled(4000, 0.05)..[2000] = 1.0;
      final peaks = PeakEnvelope.fromAmplitudes(samples);
      expect(peaks[200], 255, reason: 'the bin that holds the word keeps its loudest sample');
      expect(peaks.where((p) => p == 255), hasLength(1));
    });

    test('silence stays silence, and nothing gives nothing', () {
      expect(PeakEnvelope.fromAmplitudes(List<double>.filled(100, 0)), everyElement(0));
      expect(PeakEnvelope.fromAmplitudes(const <double>[]), isEmpty);
    });

    test('NaN and negative values never break the envelope', () {
      final peaks = PeakEnvelope.fromAmplitudes([double.nan, -0.5, 0.25, double.nan]);
      expect(peaks.every((p) => p >= 0 && p <= 255), isTrue);
      expect(peaks.reduce(math.max), 255);
    });

    test('the same samples always give the same bytes', () {
      final samples = [for (var i = 0; i < 1000; i++) (i % 17) / 17];
      expect(PeakEnvelope.fromAmplitudes(samples), PeakEnvelope.fromAmplitudes(samples));
    });
  });

  group('fromWav', () {
    test('reads a 16-bit mono recording', () {
      final samples = [for (var i = 0; i < 4000; i++) i == 2000 ? 32000 : 1000];
      final peaks = PeakEnvelope.fromWav(wav(samples))!;
      expect(peaks, hasLength(400));
      expect(peaks[200], 255);
      expect(peaks[0], lessThan(40));
    });

    test('the loudest channel of a stereo file wins', () {
      // Left is quiet, right is loud on one frame.
      final samples = <int>[];
      for (var f = 0; f < 800; f++) {
        samples
          ..add(500)
          ..add(f == 400 ? 30000 : 500);
      }
      final peaks = PeakEnvelope.fromWav(wav(samples, channels: 2))!;
      expect(peaks.reduce(math.max), 255);
      expect(peaks[200], 255);
    });

    test('reads 8-bit unsigned PCM', () {
      final peaks = PeakEnvelope.fromWav(wav([128, 128, 255, 128], bits: 8))!;
      expect(peaks.reduce(math.max), 255);
    });

    test('anything that is not PCM WAV is left to another decoder', () {
      expect(PeakEnvelope.fromWav(Uint8List(10)), isNull);
      expect(PeakEnvelope.fromWav(Uint8List.fromList(List.filled(100, 7))), isNull);
      final truncated = wav([1, 2, 3, 4]).sublist(0, 30);
      expect(PeakEnvelope.fromWav(truncated), isNull);
      final mp3ish = wav([1, 2, 3, 4])..[20] = 85;
      expect(PeakEnvelope.fromWav(mp3ish), isNull, reason: 'a non-PCM format tag');
    });

    test('an empty data chunk is an empty envelope, not an error', () {
      expect(PeakEnvelope.fromWav(wav(const [])), isEmpty);
    });
  });

  group('fallback', () {
    test('is deterministic for a seed and differs between seeds', () {
      final a = PeakEnvelope.fallback('card-1', durationSec: 40);
      expect(a, PeakEnvelope.fallback('card-1', durationSec: 40));
      expect(a, isNot(PeakEnvelope.fallback('card-2', durationSec: 40)));
    });

    test('is normalized, never flat, and sized to the clip', () {
      final long = PeakEnvelope.fallback('m', durationSec: 600);
      expect(long, hasLength(400));
      expect(long.reduce(math.max), 255);
      expect(long.toSet().length, greaterThan(20));
      final short = PeakEnvelope.fallback('m', durationSec: 3);
      expect(short.length, inInclusiveRange(24, 400));
    });

    test('has pinned values so a platform difference would be caught', () {
      // The arithmetic is exact in JavaScript doubles too. If these change, the stored
      // fallback waveform of an existing vault would redraw.
      final peaks = PeakEnvelope.fallback('pin', durationSec: 12);
      expect(peaks, hasLength(96));
      expect(peaks.sublist(0, 8), [121, 134, 133, 124, 121, 112, 9, 12]);
    });
  });
  group('slice and unit', () {
    final peaks = [for (var i = 0; i < 100; i++) i / 100];

    test('the whole recording is its own slice', () {
      expect(PeakEnvelope.slice(peaks, startSec: 0, endSec: 60, totalSec: 60), peaks);
    });

    test('a slice keeps the matching part of the envelope', () {
      final part = PeakEnvelope.slice(peaks, startSec: 15, endSec: 30, totalSec: 60);
      // 100 peaks cover 60 s, so 15 s to 30 s is peaks 25 to 49.
      expect(part.first, 0.25);
      expect(part, hasLength(25));
    });

    test('a slice is never empty and never leaves the recording', () {
      expect(PeakEnvelope.slice(peaks, startSec: 59.99, endSec: 70, totalSec: 60), isNotEmpty);
      expect(PeakEnvelope.slice(peaks, startSec: -5, endSec: 0.001, totalSec: 60), isNotEmpty);
      expect(PeakEnvelope.slice(const [], startSec: 0, endSec: 1, totalSec: 1), isEmpty);
    });

    test('toUnit maps bytes to [0, 1]', () {
      expect(PeakEnvelope.toUnit(Uint8List.fromList([0, 255, 51])), [0, 1, 0.2]);
    });
  });
}
