import 'package:vesper_core/vesper_core.dart' show AudioSlice;

/// The part of an unmodified recording a card plays (spec 02 task 8.2, Requirement 5.4).
///
/// A Brain Dump child card holds `{startSec, endSec}` into the master audio. The master
/// file is never cut (GR-04): the player seeks to [start] and stops itself at [end].
class SliceWindow {
  const SliceWindow({required this.start, this.end});

  /// The whole recording.
  const SliceWindow.whole() : start = Duration.zero, end = null;

  factory SliceWindow.fromSlice(AudioSlice? slice) {
    if (slice == null) return const SliceWindow.whole();
    return SliceWindow(
      start: Duration(milliseconds: (slice.startSec * 1000).round()),
      end: Duration(milliseconds: (slice.endSec * 1000).round()),
    );
  }

  final Duration start;

  /// Null plays to the end of the recording.
  final Duration? end;

  /// Whether playback at [position] has gone past this window. A small tolerance keeps
  /// a position callback that lands just short of the boundary from running on.
  bool isPast(Duration position) {
    final stop = end;
    return stop != null && position >= stop - const Duration(milliseconds: 20);
  }

  /// How long this window plays for, or null when it runs to the end of the recording.
  Duration? get length => end == null ? null : end! - start;

  /// How far [position] is through the window, in `[0, 1]`. Zero when the length is
  /// unknown.
  double progress(Duration position) {
    final total = length;
    if (total == null || total <= Duration.zero) return 0;
    final done = position - start;
    return (done.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) =>
      other is SliceWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
