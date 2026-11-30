import 'dart:math' as math;

/// One Brain Dump segment's label, before it is placed: where the segment starts as a
/// fraction of the recording and how wide its text is.
class SegmentLabelRequest {
  const SegmentLabelRequest({required this.startFraction, required this.textWidth});

  final double startFraction;
  final double textWidth;
}

/// A label with a place under the waveform.
class PlacedLabel {
  const PlacedLabel({
    required this.index,
    required this.left,
    required this.width,
    required this.row,
  });

  /// Which segment (its index in the requests).
  final int index;
  final double left;
  final double width;
  final int row;

  double get right => left + width;
}

/// Places segment labels under a waveform [trackWidth] wide so that no two labels overlap
/// (spec 03, task 3.4).
///
/// Each label starts at its segment's start. Labels are placed in order, on the first of
/// [rows] rows where they clear the previous label by [gap]. A label that fits on no row,
/// or that would be cut to a stub at the right edge, is left out: its segment is still
/// reachable on the waveform and in the transcript. Segments are expected in start order.
List<PlacedLabel> placeSegmentLabels(
  List<SegmentLabelRequest> segments, {
  required double trackWidth,
  int rows = 2,
  double gap = 8,
  double minStub = 40,
}) {
  final placed = <PlacedLabel>[];
  final rowRight = List<double>.filled(rows, double.negativeInfinity);
  for (var i = 0; i < segments.length; i++) {
    final request = segments[i];
    final left = request.startFraction.clamp(0.0, 1.0) * trackWidth;
    final available = trackWidth - left;
    if (available <= 0) continue;
    final width = math.min(request.textWidth, available);
    // A label cut to a stub says nothing.
    if (width < request.textWidth && width < minStub) continue;
    for (var row = 0; row < rows; row++) {
      if (left >= rowRight[row] + gap || rowRight[row] == double.negativeInfinity) {
        placed.add(PlacedLabel(index: i, left: left, width: width, row: row));
        rowRight[row] = left + width;
        break;
      }
    }
  }
  return placed;
}
