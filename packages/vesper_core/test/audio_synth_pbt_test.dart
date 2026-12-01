@Tags(['pbt'])
library;

import 'dart:typed_data';

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/pbt.dart';

/// PBT (spec 06, task 2.1, Requirements 2.1 and 2.3): whatever the seed, every procedural
/// sound is quiet (peak at or under -18 dBFS), short (at most 1.2 s), finite, deterministic,
/// and ends without a click.
void main() {
  configurePbt();

  final sfxArb = constantFrom<Sfx>(Sfx.values);
  final seedArb = integer(min: 0, max: 0x7fffffff);

  property('peak is at most -18 dBFS for any sound and seed', () {
    forAll(combine2(sfxArb, seedArb), (pair) {
      final (sfx, seed) = pair;
      final peak = Synth.peakDbfs(Synth.render(sfx, seed: seed));
      expect(peak, lessThanOrEqualTo(Synth.maxPeakDbfs));
      // It is also audible: normalization puts the peak on its target, not at silence.
      expect(peak, closeTo(Synth.targetDbfs[sfx]!, 0.01));
    });
  });

  property('length is at most 1.2 s and never empty', () {
    forAll(combine2(sfxArb, seedArb), (pair) {
      final (sfx, seed) = pair;
      final pcm = Synth.render(sfx, seed: seed);
      expect(pcm, isNotEmpty);
      expect(Synth.seconds(pcm), lessThanOrEqualTo(Synth.maxSeconds));
    });
  });

  property('the same seed gives the same samples, bit for bit', () {
    forAll(combine2(sfxArb, seedArb), (pair) {
      final (sfx, seed) = pair;
      final a = Synth.render(sfx, seed: seed);
      final b = Synth.render(sfx, seed: seed);
      expect(a.length, b.length);
      for (var i = 0; i < a.length; i++) {
        expect(a[i], b[i], reason: 'sample $i');
      }
    });
  });

  property('no sample is NaN or infinite, and all stay inside [-1, 1]', () {
    forAll(combine2(sfxArb, seedArb), (pair) {
      final (sfx, seed) = pair;
      for (final s in Synth.render(sfx, seed: seed)) {
        expect(s.isFinite, isTrue);
        expect(s.abs(), lessThanOrEqualTo(1.0));
      }
    });
  });

  property('every sound ends close to silence, so it does not click', () {
    forAll(combine2(sfxArb, seedArb), (pair) {
      final (sfx, seed) = pair;
      final pcm = Synth.render(sfx, seed: seed);
      final peak = pcm.fold<double>(0, (m, s) => s.abs() > m ? s.abs() : m);
      expect(pcm.last.abs(), lessThanOrEqualTo(peak * 0.02));
    });
  });

  property('different seeds give different noise (whisper and crackle)', () {
    forAll(combine2(integer(min: 0, max: 0x7ffffff), integer(min: 1, max: 1000)), (pair) {
      final (seed, delta) = pair;
      for (final sfx in [Sfx.whisper, Sfx.crackle]) {
        final a = Synth.render(sfx, seed: seed);
        final b = Synth.render(sfx, seed: seed + delta);
        var differs = false;
        for (var i = 0; i < a.length && !differs; i++) {
          differs = a[i] != b[i];
        }
        expect(differs, isTrue, reason: '$sfx seed $seed vs ${seed + delta}');
      }
    });
  });

  property('WAV encoding keeps the sample count and a valid header', () {
    forAll(combine2(sfxArb, seedArb), (pair) {
      final (sfx, seed) = pair;
      final pcm = Synth.render(sfx, seed: seed);
      final wav = Wav.encode16(pcm);
      expect(wav.length, Wav.headerBytes + pcm.length * 2);
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      final view = ByteData.sublistView(wav);
      expect(view.getUint32(4, Endian.little), wav.length - 8);
      expect(view.getUint32(40, Endian.little), pcm.length * 2);
    });
  });
}
