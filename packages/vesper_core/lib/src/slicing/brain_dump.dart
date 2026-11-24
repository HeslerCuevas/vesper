import '../model/common.dart' show AudioSlice;

/// One transcribed word with its time in the master recording, in seconds.
class TimedWord {
  const TimedWord({required this.text, required this.startSec, required this.endSec});

  final String text;
  final double startSec;
  final double endSec;
}

/// The shortest child card of a Brain Dump (Requirement 5): anything shorter merges
/// into its neighbor.
const double minBrainDumpSliceSec = 3;

/// Turns the topic boundaries a model proposes into the slices child cards play
/// (spec 02 task 8.1, Requirement 5.3, PBT P4).
///
/// The model is an untrusted source of numbers, so whatever it returns, the result
/// always satisfies:
///
/// - the slices are sorted and contiguous: the first starts at 0, each starts where the
///   one before ended, and the last ends at [totalSec];
/// - `0 <= startSec < endSec <= totalSec` for every slice;
/// - every boundary between two slices is the start time of a word in [words];
/// - with more than one slice, every slice is at least [minSliceSec] long.
///
/// Steps: drop boundaries that are not finite or not inside `(0, totalSec)`; snap each
/// to the start of the nearest word (the earlier one on a tie); sort and deduplicate;
/// then merge slices shorter than [minSliceSec] into a neighbor by dropping their
/// boundary. With no usable word or boundary the whole recording is one slice. When
/// [totalSec] is not a positive finite number there are no slices.
List<AudioSlice> snapSlices({
  required List<TimedWord> words,
  required List<double> modelBoundaries,
  required double totalSec,
  double minSliceSec = minBrainDumpSliceSec,
}) {
  if (!totalSec.isFinite || totalSec <= 0) return const [];

  // Candidate cut points: word starts strictly inside the recording.
  final starts = <double>{
    for (final w in words)
      if (w.startSec.isFinite && w.startSec > 0 && w.startSec < totalSec) w.startSec,
  }.toList()..sort();

  final snapped = <double>{};
  if (starts.isNotEmpty) {
    for (final b in modelBoundaries) {
      if (!b.isFinite || b <= 0 || b >= totalSec) continue;
      snapped.add(_nearest(starts, b));
    }
  }
  final sorted = snapped.toList()..sort();

  // Keep a boundary only when it leaves a long enough slice behind it...
  final kept = <double>[];
  var last = 0.0;
  for (final b in sorted) {
    if (b - last >= minSliceSec) {
      kept.add(b);
      last = b;
    }
  }
  // ...and a long enough one after the final boundary.
  while (kept.isNotEmpty && totalSec - kept.last < minSliceSec) {
    kept.removeLast();
  }

  final edges = [0.0, ...kept, totalSec];
  return [
    for (var i = 0; i < edges.length - 1; i++) AudioSlice(startSec: edges[i], endSec: edges[i + 1]),
  ];
}

/// The value in [sortedStarts] closest to [x]; the smaller one when two are equally close.
double _nearest(List<double> sortedStarts, double x) {
  var lo = 0;
  var hi = sortedStarts.length - 1;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (sortedStarts[mid] < x) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  // `lo` is the first start >= x (or the last start when every start is smaller).
  if (lo == 0) return sortedStarts[0];
  final after = sortedStarts[lo];
  final before = sortedStarts[lo - 1];
  if (after < x) return after;
  return (x - before) <= (after - x) ? before : after;
}
