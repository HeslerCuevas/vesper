import 'dart:math' as math;
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// The default sounds a person hears, and the encoder that carries them to a phone.
void main() {
  group('the default sounds', () {
    test('each one is within the quiet, short budget with its designed length', () {
      final lengths = {Sfx.whisper: 0.40, Sfx.chime: 1.10, Sfx.crackle: 0.90};
      for (final sfx in Sfx.values) {
        final pcm = Synth.render(sfx);
        expect(Synth.seconds(pcm), closeTo(lengths[sfx]!, 0.001), reason: '$sfx');
        expect(Synth.peakDbfs(pcm), closeTo(Synth.targetDbfs[sfx]!, 0.01), reason: '$sfx');
      }
    });

    test('rendering is repeatable', () {
      for (final sfx in Sfx.values) {
        expect(Synth.render(sfx), Synth.render(sfx), reason: '$sfx');
      }
    });

    test('the chime holds its two partials: 1318 Hz and 1975 Hz stand out', () {
      final pcm = Synth.chime();
      double power(double hz) {
        // Single-bin DFT over the first 0.25 s, where the chime is still loud.
        final n = (0.25 * Synth.sampleRate).round();
        var re = 0.0;
        var im = 0.0;
        for (var i = 0; i < n; i++) {
          final w = 2 * math.pi * hz * i / Synth.sampleRate;
          re += pcm[i] * math.cos(w);
          im -= pcm[i] * math.sin(w);
        }
        return math.sqrt(re * re + im * im);
      }

      expect(power(1318), greaterThan(power(1100) * 8));
      expect(power(1975), greaterThan(power(1700) * 8));
    });

    test('the chime starts softly and the whisper swells then fades', () {
      final chime = Synth.chime();
      expect(chime[0].abs(), lessThan(0.001), reason: 'starts at zero');
      final whisper = Synth.whisper();
      double rms(int from, int to) {
        var sum = 0.0;
        for (var i = from; i < to; i++) {
          sum += whisper[i] * whisper[i];
        }
        return math.sqrt(sum / (to - from));
      }

      final sr = Synth.sampleRate;
      final early = rms((0.03 * sr).round(), (0.08 * sr).round());
      final late = rms((0.30 * sr).round(), (0.35 * sr).round());
      expect(early, greaterThan(late * 3));
    });

    test('the crackle has clicks: it is not a steady tone', () {
      final pcm = Synth.crackle();
      // After the hiss (first 120 ms) the signal is made of sparse clicks, so most of the
      // quiet samples are far below the loudest.
      final from = (0.15 * Synth.sampleRate).round();
      var peak = 0.0;
      var quiet = 0;
      for (var i = from; i < pcm.length; i++) {
        peak = math.max(peak, pcm[i].abs());
      }
      for (var i = from; i < pcm.length; i++) {
        if (pcm[i].abs() < peak * 0.1) quiet++;
      }
      expect(quiet / (pcm.length - from), greaterThan(0.8));
    });
  });

  group('Wav', () {
    test('writes 16-bit mono PCM at 44.1 kHz and round-trips the samples', () {
      final pcm = Float32List.fromList([0, 0.5, -0.5, 1, -1, 2, -2]);
      final wav = Wav.encode16(pcm);
      final view = ByteData.sublistView(wav);
      expect(view.getUint16(20, Endian.little), 1);
      expect(view.getUint16(22, Endian.little), 1);
      expect(view.getUint32(24, Endian.little), 44100);
      expect(view.getUint16(34, Endian.little), 16);
      final decoded = [
        for (var i = 0; i < pcm.length; i++) view.getInt16(44 + i * 2, Endian.little),
      ];
      // Out of range samples are clamped, never wrapped.
      expect(decoded, [0, 16384, -16384, 32767, -32767, 32767, -32767]);
    });

    test('NaN becomes silence', () {
      final wav = Wav.encode16(Float32List.fromList([double.nan, double.infinity]));
      final view = ByteData.sublistView(wav);
      expect(view.getInt16(44, Endian.little), 0);
      expect(view.getInt16(46, Endian.little), 0);
    });
  });
}
