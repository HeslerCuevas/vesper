@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/pbt.dart';

/// PBT P4 (Requirement 5.3): whatever boundaries the model proposes, Brain Dump slices
/// stay inside the recording, sorted, contiguous, on word starts and at least 3 s long.
void main() {
  configurePbt();

  /// A word timeline: increasing starts with gaps from 0 up to 1.5 s (zero gaps give
  /// equal starts), word lengths from 0 to 1 s, from a start offset of 0 to 2 s.
  final wordsArb =
      combine2(
        float(min: 0, max: 2, nan: false, infinity: false),
        list(
          combine2(
            float(min: 0, max: 1.5, nan: false, infinity: false),
            float(min: 0, max: 1, nan: false, infinity: false),
          ),
          maxLength: 120,
        ),
      ).map((p) {
        var t = p.$1;
        final words = <TimedWord>[];
        for (final (gap, length) in p.$2) {
          t += gap;
          words.add(TimedWord(text: 'w', startSec: t, endSec: t + length));
          t += length;
        }
        return words;
      });

  /// Boundaries as a hostile model might write them: finite, negative, beyond the end,
  /// NaN, infinite, duplicated, and exact copies of 0 and of the total.
  Arbitrary<List<double>> boundariesArb(double total) => list(
    combine2(integer(min: 0, max: 9), float(min: -50, max: 400, nan: false, infinity: false)).map(
      (p) => switch (p.$1) {
        0 => double.nan,
        1 => double.infinity,
        2 => double.negativeInfinity,
        3 => 0.0,
        4 => total,
        _ => p.$2,
      },
    ),
    maxLength: 25,
  );

  final totalArb = combine2(
    integer(min: 0, max: 9),
    float(min: 0, max: 600, nan: false, infinity: false),
  ).map((p) => p.$1 == 0 ? [0.0, 2.9, 3.0, 5.9, 6.0, 600.0][p.$2.floor() % 6] : p.$2);

  Arbitrary<(List<TimedWord>, List<double>, double)> caseArb() =>
      combine2(wordsArb, totalArb).flatMap((p) {
        return boundariesArb(p.$2).map((b) => (p.$1, b, p.$2));
      });

  property('property: slices stay inside the recording, sorted and contiguous', () {
    forAll(caseArb(), (c) {
      final (words, boundaries, total) = c;
      final slices = snapSlices(words: words, modelBoundaries: boundaries, totalSec: total);
      if (total <= 0) {
        expect(slices, isEmpty);
        return;
      }
      expect(slices, isNotEmpty);
      expect(slices.first.startSec, 0);
      expect(slices.last.endSec, total);
      for (final (i, s) in slices.indexed) {
        expect(s.startSec, greaterThanOrEqualTo(0));
        expect(s.startSec, lessThan(s.endSec));
        expect(s.endSec, lessThanOrEqualTo(total));
        if (i > 0) expect(s.startSec, slices[i - 1].endSec, reason: 'no gap or overlap');
      }
    });
  });

  property('property: every boundary falls on the start of a word', () {
    forAll(caseArb(), (c) {
      final (words, boundaries, total) = c;
      final slices = snapSlices(words: words, modelBoundaries: boundaries, totalSec: total);
      final starts = words.map((w) => w.startSec).toSet();
      for (final s in slices.skip(1)) {
        expect(starts, contains(s.startSec), reason: 'boundary ${s.startSec}');
      }
    });
  });

  property('property: with more than one slice, every slice is at least 3 s', () {
    forAll(caseArb(), (c) {
      final (words, boundaries, total) = c;
      final slices = snapSlices(words: words, modelBoundaries: boundaries, totalSec: total);
      if (slices.length > 1) {
        for (final s in slices) {
          expect(s.endSec - s.startSec, greaterThanOrEqualTo(minBrainDumpSliceSec));
        }
      }
    });
  });

  property('property: slicing again at its own boundaries changes nothing', () {
    forAll(caseArb(), (c) {
      final (words, boundaries, total) = c;
      final once = snapSlices(words: words, modelBoundaries: boundaries, totalSec: total);
      final again = snapSlices(
        words: words,
        modelBoundaries: [for (final s in once.skip(1)) s.startSec],
        totalSec: total,
      );
      expect(again, once);
    });
  });

  property('property: a lone boundary snaps to the nearest word start, the earlier on a tie', () {
    // Dense words every 0.5 s on a 60 s recording, one boundary somewhere inside.
    final words = [
      for (var i = 0; i < 120; i++) TimedWord(text: 'w', startSec: i * 0.5, endSec: i * 0.5 + 0.3),
    ];
    forAll(float(min: 3.5, max: 56, nan: false, infinity: false), (b) {
      final slices = snapSlices(words: words, modelBoundaries: [b], totalSec: 60);
      expect(slices, hasLength(2));
      final cut = slices[1].startSec;
      final candidates = words.map((w) => w.startSec).where((s) => s > 0);
      final best = candidates.map((s) => (s - b).abs()).reduce((a, c) => a < c ? a : c);
      expect((cut - b).abs(), closeTo(best, 1e-9));
    });
  });

  property('property: no usable boundary or word gives one slice for the whole recording', () {
    forAll(float(min: 0.001, max: 600, nan: false, infinity: false), (total) {
      final whole = [AudioSlice(startSec: 0, endSec: total)];
      expect(snapSlices(words: const [], modelBoundaries: [total / 2], totalSec: total), whole);
      expect(
        snapSlices(
          words: [const TimedWord(text: 'w', startSec: 1, endSec: 2)],
          modelBoundaries: const [],
          totalSec: total,
        ),
        whole,
      );
    });
  });

  group('named cases', () {
    List<TimedWord> every(double step, double until) => [
      for (var t = 0.0; t < until; t += step) TimedWord(text: 'w', startSec: t, endSec: t + 0.2),
    ];

    test('boundaries snap to word starts and merge short slices', () {
      final slices = snapSlices(
        words: every(1, 30),
        modelBoundaries: [10.4, 11.2, 20.6],
        totalSec: 30,
      );
      // 10.4 -> 10, 11.2 -> 11 (too close to 10, dropped), 20.6 -> 21.
      expect(slices.map((s) => (s.startSec, s.endSec)), [(0, 10), (10, 21), (21, 30)]);
    });

    test('a boundary too close to the end is dropped', () {
      final slices = snapSlices(words: every(1, 30), modelBoundaries: [10, 28], totalSec: 30);
      expect(slices.map((s) => (s.startSec, s.endSec)), [(0, 10), (10, 30)]);
    });

    test('hostile numbers are ignored', () {
      final slices = snapSlices(
        words: every(1, 30),
        modelBoundaries: [double.nan, double.infinity, -5, 0, 30, 99, 15],
        totalSec: 30,
      );
      expect(slices.map((s) => (s.startSec, s.endSec)), [(0, 15), (15, 30)]);
    });

    test('a recording that is not positive has no slices', () {
      for (final total in [0.0, -1.0, double.nan, double.infinity]) {
        expect(snapSlices(words: every(1, 5), modelBoundaries: [2], totalSec: total), isEmpty);
      }
    });

    test('regression: a recording shorter than two slices stays whole', () {
      final slices = snapSlices(words: every(0.5, 5), modelBoundaries: [2.5], totalSec: 5);
      expect(slices, hasLength(1));
    });
  });
}
