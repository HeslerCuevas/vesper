import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  TranscriptSegment seg(double start, double end) =>
      TranscriptSegment(text: 'words at $start', startSec: start, endSec: end);

  final segments = [for (var s = 0.0; s < 30; s += 5) seg(s, s + 5)];

  test('one child per topic, each with its slice and transcript', () {
    final plan = planBrainDump(
      topics: const [
        BrainDumpTopic(title: 'Groceries', boundarySec: 0),
        BrainDumpTopic(title: 'Work plan', boundarySec: 10),
        BrainDumpTopic(title: 'Gift ideas', boundarySec: 20),
      ],
      segments: segments,
      totalSec: 30,
    );
    expect([for (final c in plan) c.title], ['Groceries', 'Work plan', 'Gift ideas']);
    expect([for (final c in plan) (c.slice.startSec, c.slice.endSec)], [
      (0.0, 10.0),
      (10.0, 20.0),
      (20.0, 30.0),
    ]);
    expect([for (final s in plan[1].segments) s.startSec], [10.0, 15.0]);
  });

  test('a topic too short to stand alone merges into its neighbor', () {
    final plan = planBrainDump(
      topics: const [
        BrainDumpTopic(title: 'A', boundarySec: 0),
        BrainDumpTopic(title: 'B', boundarySec: 1),
        BrainDumpTopic(title: 'C', boundarySec: 20),
      ],
      segments: segments,
      totalSec: 30,
    );
    expect([for (final c in plan) c.title], ['A', 'C']);
    expect(plan.first.slice.endSec, 20);
  });

  test('a slice that lost its topic takes the nearest earlier one, else Part N', () {
    final plan = planBrainDump(
      topics: const [BrainDumpTopic(title: 'Only topic', boundarySec: 12)],
      segments: segments,
      totalSec: 30,
    );
    expect([for (final c in plan) c.title], ['Part 1', 'Only topic']);
  });

  test('hostile boundaries still give ordered, contiguous slices inside the recording', () {
    final plan = planBrainDump(
      topics: const [
        BrainDumpTopic(title: 'nan', boundarySec: double.nan),
        BrainDumpTopic(title: 'negative', boundarySec: -5),
        BrainDumpTopic(title: 'past the end', boundarySec: 99),
        BrainDumpTopic(title: 'ok', boundarySec: 15),
      ],
      segments: segments,
      totalSec: 30,
    );
    expect(plan.first.slice.startSec, 0);
    expect(plan.last.slice.endSec, 30);
    for (var i = 1; i < plan.length; i++) {
      expect(plan[i].slice.startSec, plan[i - 1].slice.endSec);
    }
  });

  test('a recording with one topic makes no children', () {
    expect(
      planBrainDump(
        topics: const [BrainDumpTopic(title: 'One', boundarySec: 0)],
        segments: segments,
        totalSec: 30,
      ),
      isEmpty,
    );
  });
}
