import 'package:material_ui/material_ui.dart';

import '../stream/waveform_bars.dart';

/// The EVP waveform: rounded warm-stone bars, 2 dp wide with a 3 dp gap (spec 02 task
/// 2.5). It draws the live recording here and the stored clip's playback in spec 03, so
/// both look like the same instrument.
///
/// [amplitudes] are loudness values in `[0, 1]`, oldest first. Live, the newest value
/// sits at the right edge and the line scrolls left; with fewer values than bars the
/// left side rests at the minimum height.
class EvpWaveform extends StatelessWidget {
  const EvpWaveform({
    required this.amplitudes,
    this.height = 24,
    this.progress = 0,
    this.barWidth = 2,
    this.gap = 3,
    super.key,
  });

  final List<double> amplitudes;
  final double height;

  /// Fraction [0, 1] already played, for playback.
  final double progress;
  final double barWidth;
  final double gap;

  /// Shortest bar, as a fraction of [height].
  static const restingHeight = 0.12;

  /// The bar heights to draw for [count] bars: the latest [count] amplitudes, padded on
  /// the left with resting bars, each lifted to at least [restingHeight].
  static List<double> heightsFor(List<double> amplitudes, int count) {
    final recent = amplitudes.length > count
        ? amplitudes.sublist(amplitudes.length - count)
        : amplitudes;
    return [
      for (var i = 0; i < count - recent.length; i++) restingHeight,
      for (final a in recent) restingHeight + (1 - restingHeight) * a.clamp(0.0, 1.0),
    ];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.maxWidth.isFinite ? constraints.maxWidth : 240.0;
      final count = ((available + gap) / (barWidth + gap)).floor().clamp(1, 96);
      return Align(
        alignment: Alignment.centerRight,
        child: WaveformBars(
          heights: heightsFor(amplitudes, count),
          height: height,
          progress: progress,
          barWidth: barWidth,
          gap: gap,
        ),
      );
    },
  );
}
