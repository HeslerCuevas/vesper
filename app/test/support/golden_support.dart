import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// A golden comparator that forgives a sliver of anti-aliasing noise.
///
/// Goldens are recorded on one machine and checked on others (a Windows laptop, a Linux CI
/// runner). The scenes use the test font (Ahem) so text is solid blocks, which keeps the
/// pixels nearly identical everywhere; [tolerance] absorbs the rest. A moved, resized or
/// recolored element changes far more than 0.4% of a card and still fails.
class TolerantGoldenComparator extends LocalFileComparator {
  TolerantGoldenComparator(super.testFile, {this.tolerance = 0.004});

  /// Largest fraction of differing pixels that still passes.
  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= tolerance) return true;
    final error = await generateFailureOutput(result, golden, basedir);
    throw FlutterError(error);
  }
}

/// Makes `matchesGoldenFile` in the current test file tolerant (see
/// [TolerantGoldenComparator]). Call from `setUpAll`.
void useTolerantGoldens({double tolerance = 0.004}) {
  final current = goldenFileComparator;
  if (current is LocalFileComparator) {
    goldenFileComparator = TolerantGoldenComparator(
      current.basedir.resolve('golden_test.dart'),
      tolerance: tolerance,
    );
  }
}
