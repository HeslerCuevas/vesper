@Tags(['pbt'])
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/pbt.dart';

/// PBT: whatever a recorder, a decoder or a hostile file hands over, the peak envelope is
/// a short, bounded, normalized byte string, and slicing it never leaves the recording.
void main() {
  configurePbt();

  final samplesArb = list(float(min: -2, max: 2, nan: true, infinity: false), maxLength: 3000);

  property('peaks are at most 400 bytes, one per sample when short, loudest at 255', () {
    forAll(samplesArb, (samples) {
      final peaks = PeakEnvelope.fromAmplitudes(samples);
      expect(peaks.length, math.min(samples.length, PeakEnvelope.targetCount));
      final anySound = samples.any((s) => !s.isNaN && s != 0);
      if (peaks.isNotEmpty) {
        expect(peaks.reduce(math.max), anySound ? 255 : 0);
      }
    });
  });

  property('every bin keeps the loudest sample it covers', () {
    forAll(list(float(min: 0, max: 1, nan: false, infinity: false), maxLength: 3000), (samples) {
      if (samples.isEmpty) return;
      final top = samples.reduce(math.max);
      if (top <= 0) return;
      final peaks = PeakEnvelope.fromAmplitudes(samples);
      final at = samples.indexOf(top);
      final bin = math.min(peaks.length - 1, at * peaks.length ~/ samples.length);
      expect(peaks[bin], 255, reason: 'the loudest sample sits in its bin at full height');
    });
  });

  property('scaling the loudness does not change the envelope (it is normalized)', () {
    forAll(
      combine2(
        list(float(min: 0, max: 1, nan: false, infinity: false), maxLength: 800),
        float(min: 0.1, max: 4, nan: false, infinity: false),
      ),
      (pair) {
        final (samples, gain) = pair;
        final a = PeakEnvelope.fromAmplitudes(samples);
        final b = PeakEnvelope.fromAmplitudes([for (final s in samples) s * gain]);
        expect(a.length, b.length);
        for (var i = 0; i < a.length; i++) {
          expect((a[i] - b[i]).abs(), lessThanOrEqualTo(1), reason: 'rounding only');
        }
      },
    );
  });

  property('the fallback is deterministic and bounded for any seed and length', () {
    forAll(combine2(string(maxLength: 40), float(min: 0, max: 700, nan: false, infinity: false)), (
      pair,
    ) {
      final a = PeakEnvelope.fallback(pair.$1, durationSec: pair.$2);
      expect(a, PeakEnvelope.fallback(pair.$1, durationSec: pair.$2));
      expect(a.length, inInclusiveRange(24, PeakEnvelope.targetCount));
      expect(a.reduce(math.max), 255);
    });
  });

  property('a slice stays inside the recording and is never empty', () {
    forAll(
      combine3(
        integer(min: 1, max: 500),
        float(min: -100, max: 800, nan: false, infinity: false),
        float(min: -100, max: 800, nan: false, infinity: false),
      ),
      (t) {
        final peaks = [for (var i = 0; i < t.$1; i++) i / t.$1];
        final start = math.min(t.$2, t.$3);
        final end = math.max(t.$2, t.$3);
        final part = PeakEnvelope.slice(peaks, startSec: start, endSec: end, totalSec: 600);
        expect(part, isNotEmpty);
        expect(part.length, lessThanOrEqualTo(peaks.length));
        expect(peaks.contains(part.first), isTrue);
      },
    );
  });

  property('arbitrary bytes never crash the WAV reader', () {
    forAll(list(integer(min: 0, max: 255), maxLength: 400), (bytes) {
      final out = PeakEnvelope.fromWav(Uint8List.fromList(bytes));
      if (out != null) expect(out.length, lessThanOrEqualTo(PeakEnvelope.targetCount));
    });
  });
}
