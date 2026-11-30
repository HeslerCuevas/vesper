import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_colors.dart';

/// Where the bars of an EVP waveform sit, shared by the painter and by tap-to-seek so
/// both agree on the same timeline.
abstract final class EvpGeometry {
  static const double barWidth = 2;
  static const double gap = 3;

  /// How many bars fit in [width]: 2 dp wide with a 3 dp gap.
  static int barCountFor(double width) {
    if (!width.isFinite || width < barWidth) return 0;
    return ((width + gap) / (barWidth + gap)).floor();
  }

  /// The width the bars of [count] actually cover.
  static double usedWidth(int count) => count <= 0 ? 0 : count * (barWidth + gap) - gap;

  /// The fraction of the clip under the pointer at [dx] in a waveform [width] wide, in
  /// `[0, 1]`. It is continuous (not snapped to a bar), so a tap lands within half a pixel
  /// of audio of the finger.
  static double fractionAt(double dx, double width) {
    final used = usedWidth(barCountFor(width));
    if (used <= 0) return 0;
    return (dx / used).clamp(0.0, 1.0);
  }

  /// Resamples [peaks] to [count] bars, keeping the loudest value of each bin so a short
  /// spike never disappears when the waveform is narrow.
  static List<double> resample(List<double> peaks, int count) {
    if (count <= 0 || peaks.isEmpty) return const [];
    final n = peaks.length;
    return List<double>.generate(count, (i) {
      final from = (i * n / count).floor();
      final to = ((i + 1) * n / count).ceil().clamp(from + 1, n);
      var loudest = 0.0;
      for (var j = from; j < to; j++) {
        if (peaks[j] > loudest) loudest = peaks[j];
      }
      return loudest;
    }, growable: false);
  }
}

/// Draws a voice clip as rounded vertical bars (spec 03, task 3.3; design-system "EVP
/// waveforms"): 2 dp wide, 3 dp apart, warm `mist` for what is ahead and `textPrimary` for
/// what has played. Brain Dump topic boundaries are 1 dp terracotta vertical lines. It is flat:
/// there is no glow, no blur and no shadow.
///
/// [peaks] are loudness values in `[0, 1]`, resampled to however many bars fit the width at
/// paint time, so one list serves a card, the drawer and a tablet sheet.
class EvpPainter extends CustomPainter {
  EvpPainter({required this.peaks, this.progress = 0, this.fractures = const []});

  final List<double> peaks;

  /// Fraction `[0, 1]` of the clip already played.
  final double progress;

  /// Where Brain Dump topics change, as fractions `[0, 1]` of the clip.
  final List<double> fractures;

  /// The quietest bar, as a fraction of the height, so silence still reads as a waveform.
  static const double minBar = 0.12;

  /// A fracture line is 1 dp wide.
  static const double fractureWidth = 1;

  @override
  void paint(Canvas canvas, Size size) {
    final count = EvpGeometry.barCountFor(size.width);
    if (count == 0 || peaks.isEmpty) return;
    final bars = EvpGeometry.resample(peaks, count);
    final rest = Paint()..color = VesperColors.mist;
    final played = Paint()..color = VesperColors.textPrimary;
    final head = progress.clamp(0.0, 1.0) * count;
    const radius = Radius.circular(EvpGeometry.barWidth / 2);
    for (var i = 0; i < count; i++) {
      final h = size.height * (minBar + (1 - minBar) * bars[i].clamp(0.0, 1.0));
      final x = i * (EvpGeometry.barWidth + EvpGeometry.gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, (size.height - h) / 2, EvpGeometry.barWidth, h),
          radius,
        ),
        i + 0.5 <= head ? played : rest,
      );
    }
    if (fractures.isNotEmpty) {
      final used = EvpGeometry.usedWidth(count);
      final line = Paint()
        ..color = VesperColors.accent
        ..strokeWidth = fractureWidth
        ..style = PaintingStyle.stroke;
      for (final f in fractures) {
        if (f <= 0 || f >= 1) continue;
        // Centered in the gap before the bar that starts the new topic.
        final x = (f * used).roundToDouble() + 0.5;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      }
    }
  }

  @override
  bool shouldRepaint(EvpPainter old) =>
      old.progress != progress ||
      !listEquals(old.peaks, peaks) ||
      !listEquals(old.fractures, fractures);
}
