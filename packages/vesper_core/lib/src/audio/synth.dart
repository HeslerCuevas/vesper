import 'dart:math' as math;
import 'dart:typed_data';

/// The three procedural sounds of Vesper (spec 06, Requirement 2). There are no audio files:
/// each one is synthesized from noise and sines.
enum Sfx {
  /// A parchment whisper, played when a memory opens.
  whisper,

  /// A crystal chime, played when digestion completes.
  chime,

  /// An ember crackle, played as a card dissolves.
  crackle,
}

/// Pure Dart synthesis of the [Sfx] sounds as mono Float32 PCM at 44.1 kHz.
///
/// Nothing here touches a platform API, so the same bytes come out on the Dart VM, Android,
/// iOS and WebAssembly, and the properties (quiet, short, finite, deterministic) are
/// testable with `dart test`. The web plays the PCM through an `AudioBuffer`; phones wrap it
/// in a WAV for `just_audio` (see `Wav`).
///
/// Every sound is normalized so its peak lands exactly on its target level, which sits at
/// least 2 dB under the −18 dBFS ceiling of Requirement 2.3.
abstract final class Synth {
  static const int sampleRate = 44100;

  /// The loudest any sound may be (Requirement 2.3).
  static const double maxPeakDbfs = -18;

  /// The longest any sound may be (Requirement 2.3).
  static const double maxSeconds = 1.2;

  /// Where each sound's peak is set.
  static const Map<Sfx, double> targetDbfs = {Sfx.whisper: -24, Sfx.chime: -20, Sfx.crackle: -22};

  /// The seed of the sound a person hears. Fixed, so a whisper always sounds like the
  /// same whisper.
  static const Map<Sfx, int> defaultSeed = {
    Sfx.whisper: 0x5eed01,
    Sfx.chime: 0x5eed02,
    Sfx.crackle: 0x5eed03,
  };

  /// Renders [sfx]. The same [seed] always gives the same samples; the chime has no noise,
  /// so it ignores the seed.
  static Float32List render(Sfx sfx, {int? seed}) {
    final s = seed ?? defaultSeed[sfx]!;
    return switch (sfx) {
      Sfx.whisper => whisper(seed: s),
      Sfx.chime => chime(),
      Sfx.crackle => crackle(seed: s),
    };
  }

  /// White noise through a band-pass that sweeps from 2.5 kHz down to 1.2 kHz. A 30 ms
  /// attack, a 350 ms decay, and a short taper to silence: 0.4 s, peak −24 dBFS.
  static Float32List whisper({int seed = 0x5eed01}) {
    const attack = 0.030;
    const decay = 0.350;
    const taper = 0.020;
    const total = attack + decay + taper;
    final n = (total * sampleRate).round();
    final rng = _Rng(seed);
    final filter = _BandPass();
    final out = Float32List(n);
    for (var i = 0; i < n; i++) {
      final t = i / sampleRate;
      if (i % 16 == 0) {
        filter.tune(2500 + (1200 - 2500) * (t / total), 1.2);
      }
      final noise = rng.nextSigned();
      final env = t < attack ? t / attack : math.exp(-5 * (t - attack) / decay);
      final tail = total - t < taper ? (total - t) / taper : 1.0;
      out[i] = filter.process(noise) * env * tail;
    }
    return _normalize(out, targetDbfs[Sfx.whisper]!);
  }

  /// Two sines (1318 Hz and 1975 Hz, the second +3 cents) with a 2 ms attack and an
  /// exponential decay, time constant 0.35 s, faded out over the last 100 ms so the cut at
  /// 1.1 s does not click. Peak −20 dBFS.
  static Float32List chime() {
    const length = 1.1;
    const fade = 0.100;
    final n = (length * sampleRate).round();
    const f1 = 1318.0;
    final f2 = 1975.0 * math.pow(2, 3 / 1200);
    final out = Float32List(n);
    for (var i = 0; i < n; i++) {
      final t = i / sampleRate;
      final tone = math.sin(2 * math.pi * f1 * t) + 0.6 * math.sin(2 * math.pi * f2 * t);
      final attack = t < 0.002 ? t / 0.002 : 1.0;
      final tail = length - t < fade ? (length - t) / fade : 1.0;
      out[i] = tone * attack * math.exp(-t / 0.35) * tail;
    }
    return _normalize(out, targetDbfs[Sfx.chime]!);
  }

  /// Poisson-distributed clicks (40 per second on average) through a 1.5 to 4 kHz
  /// band-pass, fading as the ember dies, over a 120 ms low hiss. 0.9 s, peak −22 dBFS.
  static Float32List crackle({int seed = 0x5eed03}) {
    const length = 0.9;
    const clicksPerSecond = 40.0;
    const hissLength = 0.120;
    const taper = 0.040;
    final n = (length * sampleRate).round();
    final rng = _Rng(seed);
    // Centered between 1.5 and 4 kHz (geometric mean), as wide as that range.
    final clicks = _BandPass()..tune(math.sqrt(1500 * 4000), math.sqrt(1500 * 4000) / 2500);
    var hiss = 0.0;
    final out = Float32List(n);
    for (var i = 0; i < n; i++) {
      final t = i / sampleRate;
      var impulse = 0.0;
      if (rng.nextDouble() < clicksPerSecond / sampleRate) {
        impulse = (0.3 + 0.7 * rng.nextDouble()) * (rng.nextDouble() < 0.5 ? -1 : 1);
      }
      final click = clicks.process(impulse * 8) * math.exp(-t / 0.5);
      // One-pole low-pass noise: a soft rumble under the first 120 ms.
      hiss += 0.05 * (rng.nextSigned() - hiss);
      final hissEnv = t < hissLength ? 1 - t / hissLength : 0.0;
      // A click near the end must not cut off: fade out over the last 40 ms.
      final tail = length - t < taper ? (length - t) / taper : 1.0;
      out[i] = (click + 0.9 * hiss * hissEnv) * tail;
    }
    return _normalize(out, targetDbfs[Sfx.crackle]!);
  }

  /// The loudest sample of [pcm] in dBFS, or negative infinity for silence.
  static double peakDbfs(Float32List pcm) {
    var peak = 0.0;
    for (final s in pcm) {
      final a = s.abs();
      if (a > peak) peak = a;
    }
    return peak == 0 ? double.negativeInfinity : 20 * math.log(peak) / math.ln10;
  }

  /// How long [pcm] plays, in seconds.
  static double seconds(Float32List pcm) => pcm.length / sampleRate;

  /// Scales [raw] so its peak sits exactly at [dbfs]. Silence stays silence, and a sample
  /// that is not a finite number is treated as silence rather than spread through the sound.
  static Float32List _normalize(Float32List raw, double dbfs) {
    var peak = 0.0;
    for (var i = 0; i < raw.length; i++) {
      if (!raw[i].isFinite) raw[i] = 0;
      final a = raw[i].abs();
      if (a > peak) peak = a;
    }
    if (peak == 0) return raw;
    final gain = math.pow(10, dbfs / 20) / peak;
    for (var i = 0; i < raw.length; i++) {
      raw[i] = raw[i] * gain;
    }
    return raw;
  }
}

/// A small deterministic generator (xorshift32). `dart:math`'s seeded `Random` is not
/// promised to produce the same sequence on every platform, and these sounds must.
class _Rng {
  _Rng(int seed) {
    _state = ((seed & 0xFFFFFFFF) ^ 0x9E3779B9) & 0xFFFFFFFF;
    if (_state == 0) _state = 1;
    // Small seeds start with similar states: stir them.
    for (var i = 0; i < 8; i++) {
      _next();
    }
  }

  late int _state;

  int _next() {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x & 0xFFFFFFFF;
    return _state;
  }

  /// A number in `[0, 1)`.
  double nextDouble() => (_next() >> 8) / 16777216.0;

  /// A number in `[-1, 1)`.
  double nextSigned() => nextDouble() * 2 - 1;
}

/// A biquad band-pass (constant 0 dB peak gain) that can be retuned while it runs.
class _BandPass {
  double _b0 = 0;
  double _b2 = 0;
  double _a1 = 0;
  double _a2 = 0;
  double _x1 = 0;
  double _x2 = 0;
  double _y1 = 0;
  double _y2 = 0;

  /// Centers the filter on [hz] with quality factor [q].
  void tune(double hz, double q) {
    final w0 = 2 * math.pi * hz / Synth.sampleRate;
    final alpha = math.sin(w0) / (2 * q);
    final a0 = 1 + alpha;
    _b0 = alpha / a0;
    _b2 = -alpha / a0;
    _a1 = -2 * math.cos(w0) / a0;
    _a2 = (1 - alpha) / a0;
  }

  double process(double x) {
    final y = _b0 * x + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }
}

/// Encodes PCM as a canonical 16-bit mono WAV file, the form `just_audio` plays on phones.
abstract final class Wav {
  /// RIFF header size in bytes.
  static const int headerBytes = 44;

  static Uint8List encode16(Float32List pcm, {int sampleRate = Synth.sampleRate}) {
    final dataBytes = pcm.length * 2;
    final bytes = Uint8List(headerBytes + dataBytes);
    final view = ByteData.sublistView(bytes);
    void ascii(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        view.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    ascii(0, 'RIFF');
    view.setUint32(4, 36 + dataBytes, Endian.little);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    view.setUint32(16, 16, Endian.little); // PCM chunk size
    view.setUint16(20, 1, Endian.little); // format: integer PCM
    view.setUint16(22, 1, Endian.little); // mono
    view.setUint32(24, sampleRate, Endian.little);
    view.setUint32(28, sampleRate * 2, Endian.little); // byte rate
    view.setUint16(32, 2, Endian.little); // block align
    view.setUint16(34, 16, Endian.little); // bits per sample
    ascii(36, 'data');
    view.setUint32(40, dataBytes, Endian.little);
    for (var i = 0; i < pcm.length; i++) {
      final v = (pcm[i].isFinite ? pcm[i] : 0.0).clamp(-1.0, 1.0);
      view.setInt16(headerBytes + i * 2, (v * 32767).round(), Endian.little);
    }
    return bytes;
  }
}
