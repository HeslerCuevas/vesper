import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_colors.dart';

/// Stable, pleasant bar heights in [0.2, 1] derived from [seed], so a voice card
/// always draws the same waveform until real amplitude data replaces it (spec 03).
List<double> waveformHeights(String seed, {int count = 30}) {
  // FNV-1a: String.hashCode is not guaranteed stable across runs and platforms.
  var hash = 0x811c9dc5;
  for (final unit in seed.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  final random = math.Random(hash);
  final phase = random.nextDouble() * math.pi * 2;
  return List.generate(count, (i) {
    final envelope = 0.55 + 0.45 * math.sin(i / count * math.pi);
    final wave = 0.5 + 0.5 * math.sin(i * 0.9 + phase);
    final jitter = random.nextDouble();
    final v = envelope * (0.35 * wave + 0.65 * jitter);
    return v.clamp(0.2, 1.0);
  });
}

/// Rounded vertical bars in warm stone, 2 dp wide with a 3 dp gap (EVP, design
/// system). The played part, when any, is drawn in the primary text color.
class WaveformBars extends StatelessWidget {
  const WaveformBars({
    required this.heights,
    this.height = 20,
    this.progress = 0,
    this.barWidth = 2,
    this.gap = 3,
    super.key,
  });

  final List<double> heights;
  final double height;

  /// Fraction [0, 1] already played.
  final double progress;
  final double barWidth;
  final double gap;

  double get width => heights.length * barWidth + (heights.length - 1) * gap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, height),
      painter: _BarsPainter(heights, progress, barWidth, gap),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.heights, this.progress, this.barWidth, this.gap);

  final List<double> heights;
  final double progress;
  final double barWidth;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final rest = Paint()..color = VesperColors.mist;
    final played = Paint()..color = VesperColors.textPrimary;
    final playedBars = (heights.length * progress).floor();
    for (var i = 0; i < heights.length; i++) {
      final h = size.height * heights[i];
      final x = i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (size.height - h) / 2, barWidth, h),
        Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(rect, i < playedBars ? played : rest);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.progress != progress || !listEquals(old.heights, heights) || old.barWidth != barWidth;
}
