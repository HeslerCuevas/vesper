import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Seed media is generated here, from code, so every byte is original (NFR-07,
/// REQ-DEMO provenance in docs/ASSET_LICENSES.md). No stock images, no recorded speech.

// ---------------------------------------------------------------------------- PNG

int _crcTableEntry(int n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
  }
  return c;
}

final List<int> _crcTable = List.generate(256, _crcTableEntry);

int _crc32(List<int> bytes) {
  var c = 0xffffffff;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xff] ^ (c >> 8);
  }
  return c ^ 0xffffffff;
}

Uint8List _chunk(String type, List<int> data) {
  final body = [...ascii.encode(type), ...data];
  final out = BytesBuilder()
    ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
    ..add(body)
    ..add((ByteData(4)..setUint32(0, _crc32(body))).buffer.asUint8List());
  return out.toBytes();
}

/// A small RGB raster with filled rectangles: enough to draw a wireframe "screenshot"
/// and to measure how much of the picture each color covers.
class Raster {
  Raster(this.width, this.height, int background)
    : _pixels = Uint32List(width * height)..fillRange(0, width * height, background);

  final int width;
  final int height;
  final Uint32List _pixels;

  void fill(int x, int y, int w, int h, int rgb) {
    final x0 = math.max(0, x);
    final y0 = math.max(0, y);
    final x1 = math.min(width, x + w);
    final y1 = math.min(height, y + h);
    for (var yy = y0; yy < y1; yy++) {
      _pixels.fillRange(yy * width + x0, yy * width + x1, rgb);
    }
  }

  /// A filled rectangle with its corners cut away (a cheap rounded look).
  void card(int x, int y, int w, int h, int rgb, {int radius = 6}) {
    fill(x + radius, y, w - 2 * radius, h, rgb);
    fill(x, y + radius, w, h - 2 * radius, rgb);
    for (var i = 1; i < radius; i++) {
      final inset = (radius - math.sqrt(radius * radius - (radius - i) * (radius - i))).round();
      fill(x + inset, y + i, w - 2 * inset, 1, rgb);
      fill(x + inset, y + h - 1 - i, w - 2 * inset, 1, rgb);
    }
  }

  /// A row of "text": grey bars with word-like gaps, from [seed].
  void textLine(int x, int y, int width, int height, int rgb, int seed) {
    final random = math.Random(seed);
    var cx = x;
    while (cx < x + width) {
      final w = 14 + random.nextInt(46);
      fill(cx, y, math.min(w, x + width - cx), height, rgb);
      cx += w + 6;
    }
  }

  void circle(int cx, int cy, int r, int rgb) {
    for (var y = -r; y <= r; y++) {
      final half = math.sqrt(r * r - y * y).floor();
      fill(cx - half, cy + y, 2 * half + 1, 1, rgb);
    }
  }

  /// Share of the picture covered by each color, largest first.
  List<MapEntry<int, double>> shares() {
    final counts = <int, int>{};
    for (final p in _pixels) {
      counts[p] = (counts[p] ?? 0) + 1;
    }
    final total = _pixels.length;
    return counts.entries.map((e) => MapEntry(e.key, e.value / total)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
  }

  Uint8List encodePng() {
    final raw = BytesBuilder();
    for (var y = 0; y < height; y++) {
      raw.addByte(0); // filter: none
      for (var x = 0; x < width; x++) {
        final p = _pixels[y * width + x];
        raw
          ..addByte((p >> 16) & 0xff)
          ..addByte((p >> 8) & 0xff)
          ..addByte(p & 0xff);
      }
    }
    final header = ByteData(13)
      ..setUint32(0, width)
      ..setUint32(4, height)
      ..setUint8(8, 8) // bit depth
      ..setUint8(9, 2) // color type: truecolor
      ..setUint8(10, 0)
      ..setUint8(11, 0)
      ..setUint8(12, 0);
    final out = BytesBuilder()
      ..add(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])
      ..add(_chunk('IHDR', header.buffer.asUint8List()))
      ..add(_chunk('IDAT', ZLibEncoder(level: 9).convert(raw.toBytes())))
      ..add(_chunk('IEND', const []));
    return out.toBytes();
  }
}

String hex(int rgb) => '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

// ---------------------------------------------------------------------------- WAV

/// One spoken phrase in a synthesized voice clip, in seconds.
typedef Burst = ({double start, double end});

/// A mono 8 kHz, 8-bit WAV that sounds like muffled, rhythmic murmuring inside each
/// [bursts] window and is nearly silent between them. It contains no speech and no
/// recording of anyone: it exists so the EVP waveform, seek bar and slicing have real
/// audio with real timing to work on.
Uint8List synthVoiceWav({
  required double durationSec,
  required List<Burst> bursts,
  required int seed,
}) {
  const rate = 8000;
  final samples = (durationSec * rate).round();
  final random = math.Random(seed);
  final data = Uint8List(samples);
  var phase = 0.0;
  var phase2 = 0.0;
  for (var i = 0; i < samples; i++) {
    final t = i / rate;
    var envelope = 0.0;
    var pitch = 150.0;
    for (final b in bursts) {
      if (t >= b.start && t <= b.end) {
        final local = (t - b.start) / (b.end - b.start);
        // Phrase shape: quick attack, long body, soft release.
        final phrase = math.min(1.0, local * 12) * math.min(1.0, (1 - local) * 8);
        // Syllables at roughly 4.5 per second.
        final syllable = 0.55 + 0.45 * math.sin(2 * math.pi * 4.5 * t + b.start * 3).abs();
        envelope = phrase * syllable;
        pitch = 130 + 40 * math.sin(2 * math.pi * 0.6 * t + b.start);
        break;
      }
    }
    phase += 2 * math.pi * pitch / rate;
    phase2 += 2 * math.pi * pitch * 2.02 / rate;
    final voice = math.sin(phase) * 0.6 + math.sin(phase2) * 0.25;
    final room = (random.nextDouble() - 0.5) * 0.02;
    final value = (voice * envelope * 0.7 + room).clamp(-1.0, 1.0);
    data[i] = (128 + value * 100).round().clamp(0, 255);
  }
  final header = ByteData(44)
    ..setUint32(4, 36 + samples, Endian.little)
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate, Endian.little) // byte rate (8-bit mono)
    ..setUint16(32, 1, Endian.little)
    ..setUint16(34, 8, Endian.little)
    ..setUint32(40, samples, Endian.little);
  final bytes = header.buffer.asUint8List();
  bytes.setRange(0, 4, ascii.encode('RIFF'));
  bytes.setRange(8, 16, ascii.encode('WAVEfmt '));
  bytes.setRange(36, 40, ascii.encode('data'));
  return (BytesBuilder()
        ..add(bytes)
        ..add(data))
      .toBytes();
}
