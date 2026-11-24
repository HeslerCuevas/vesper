import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'vesper_colors.dart';

/// Grey-level RGBA pixels for a seamless noise tile. Deterministic for a seed, so
/// the texture never shimmers between rebuilds or sessions.
Uint8List noiseTilePixels({int size = 128, int seed = 0x5E5BE7}) {
  final random = Random(seed);
  final pixels = Uint8List(size * size * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    final v = random.nextInt(256);
    pixels
      ..[i] = v
      ..[i + 1] = v
      ..[i + 2] = v
      ..[i + 3] = 255;
  }
  return pixels;
}

Future<ui.Image> _decodeTile(int size) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    noiseTilePixels(size: size),
    size,
    size,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

/// The obsidian canvas with a subtle procedural stone/film grain (SRS §5.2:
/// the canvas plus 2% noise). One 128 px tile is generated once per app run and
/// repeated with an image shader; no image asset ships.
class NoiseBackground extends StatefulWidget {
  const NoiseBackground({super.key, this.intensity = 0.02, this.child});

  /// Opacity of the grain over the canvas color.
  final double intensity;
  final Widget? child;

  static const int tileSize = 128;
  static Future<ui.Image>? _tile;

  /// Shared tile, created on first use.
  static Future<ui.Image> tile() => _tile ??= _decodeTile(tileSize);

  @override
  State<NoiseBackground> createState() => _NoiseBackgroundState();
}

class _NoiseBackgroundState extends State<NoiseBackground> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    unawaited(
      NoiseBackground.tile().then((image) {
        if (mounted) setState(() => _image = image);
      }),
    );
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: NoisePainter(image: _image, intensity: widget.intensity),
      child: widget.child,
    ),
  );
}

class NoisePainter extends CustomPainter {
  const NoisePainter({required this.image, required this.intensity});

  final ui.Image? image;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = VesperColors.canvas);
    final tile = image;
    if (tile == null || intensity <= 0) return;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ImageShader(
          tile,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.identity().storage,
        )
        ..color = VesperColors.textPrimary.withValues(alpha: intensity.clamp(0.0, 1.0))
        ..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(NoisePainter old) => old.image != image || old.intensity != intensity;
}
