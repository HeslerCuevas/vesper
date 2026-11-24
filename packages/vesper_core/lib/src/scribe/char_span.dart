/// A half-open range `[start, end)` of UTF-16 code units in the captured text.
///
/// Named `CharSpan` so it never clashes with Flutter's `TextSpan` or `TextRange`
/// when the app imports `vesper_core` next to `package:flutter`.
class CharSpan {
  const CharSpan(this.start, this.end) : assert(start >= 0 && end >= start);

  final int start;
  final int end;

  int get length => end - start;

  bool overlaps(CharSpan other) => start < other.end && other.start < end;

  /// The smallest span covering both.
  CharSpan union(CharSpan other) =>
      CharSpan(start < other.start ? start : other.start, end > other.end ? end : other.end);

  String slice(String text) => text.substring(start, end);

  @override
  bool operator ==(Object other) => other is CharSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'CharSpan($start, $end)';
}
