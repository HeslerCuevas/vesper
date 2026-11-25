import '../model/common.dart' show AudioSlice, TranscriptSegment;
import '../model/digest.dart' show BrainDumpTopic;
import 'brain_dump.dart';

/// One child card of a Brain Dump, before it has an id: a title, the slice of the
/// master recording it plays and the transcript inside that slice.
class PlannedBrainDumpChild {
  const PlannedBrainDumpChild({required this.title, required this.slice, required this.segments});

  final String title;
  final AudioSlice slice;
  final List<TranscriptSegment> segments;
}

/// Turns the Medium's topics and transcript into the child cards of a Brain Dump
/// (spec 02 task 8.2, Requirement 5.2 and 5.3).
///
/// The topics are the model's, so the slices come from [snapSlices], which guarantees
/// ordered, contiguous, non-overlapping slices inside `[0, totalSec]` whose boundaries
/// are word starts, each at least [minBrainDumpSliceSec] long. Each topic names the
/// slice its start falls in; a slice with no topic start (its topic was merged away)
/// takes the nearest earlier topic, and failing that "Part N". A single slice means the
/// recording had one topic, so no children are made: the master card already says it all.
List<PlannedBrainDumpChild> planBrainDump({
  required List<BrainDumpTopic> topics,
  required List<TranscriptSegment> segments,
  required double totalSec,
}) {
  final ordered = [...topics]..sort((a, b) => a.boundarySec.compareTo(b.boundarySec));

  // The model's topic starts are already snapped to words by the backend. They are cut
  // points the client may use verbatim, alongside every segment start.
  final words = <TimedWord>[
    for (final t in ordered)
      if (t.boundarySec.isFinite)
        TimedWord(text: '', startSec: t.boundarySec, endSec: t.boundarySec),
    for (final s in segments) TimedWord(text: s.text, startSec: s.startSec, endSec: s.endSec),
  ];
  final slices = snapSlices(
    words: words,
    modelBoundaries: [for (final t in ordered) t.boundarySec],
    totalSec: totalSec,
  );
  if (slices.length < 2) return const [];

  return [
    for (final (index, slice) in slices.indexed)
      PlannedBrainDumpChild(
        title: _titleFor(slice, index, ordered),
        slice: slice,
        segments: [
          for (final s in segments)
            if (s.startSec >= slice.startSec && s.startSec < slice.endSec) s,
        ],
      ),
  ];
}

String _titleFor(AudioSlice slice, int index, List<BrainDumpTopic> ordered) {
  BrainDumpTopic? best;
  for (final t in ordered) {
    final title = t.title.trim();
    if (title.isEmpty) continue;
    if (t.boundarySec >= slice.startSec && t.boundarySec < slice.endSec) return title;
    if (t.boundarySec < slice.startSec) best = t;
  }
  final title = best?.title.trim();
  return title == null || title.isEmpty ? 'Part ${index + 1}' : title;
}
