import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// A golden comparator that forgives rasterizer edge jitter and nothing else.
///
/// Goldens are recorded on one machine and checked on others (a Windows laptop, a Linux CI
/// runner). The scenes use the test font (Ahem), so text is solid blocks, but the two
/// rasterizers place a block edge up to one pixel apart (Windows DirectWrite metrics against
/// Linux FreeType): on a text card that is about 1% of the pixels, every one on an edge, each
/// flipping between the fill and the background.
///
/// A plain "percent of differing pixels" budget cannot tell that from a real regression
/// without also letting small real regressions through. This comparator instead forgives a
/// differing pixel only when its color is one the other image has within one pixel of it
/// (see [edgeJitterOnly]). What still fails:
///
/// * a different image size,
/// * any element moved or resized by two pixels or more,
/// * a missing, added or recolored element (its pixels have no matching neighbor),
/// * a changed gradient or wash (every pixel moves by a few levels, none stays within
///   [slack] of the other image's neighborhood once the change is larger than that).
///
/// [tolerance] is the fraction of pixels that may still be unmatched after all of that.
class TolerantGoldenComparator extends LocalFileComparator {
  TolerantGoldenComparator(super.testFile, {this.tolerance = defaultTolerance, this.slack = 6});

  /// Fraction of pixels allowed to stay unmatched (0.05%: about 40 pixels of a card).
  static const double defaultTolerance = 0.0005;

  final double tolerance;

  /// Per-channel levels (of 255) a color may sit outside the neighborhood's range.
  final int slack;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final masterBytes = Uint8List.fromList(await getGoldenBytes(golden));
    final result = await GoldenFileComparator.compareLists(imageBytes, masterBytes);
    if (result.passed) return true;
    // A different size is never jitter; compareLists reports it as a 100% difference.
    if (result.diffPercent < 1) {
      final test = await decodeRgba(imageBytes);
      final master = await decodeRgba(masterBytes);
      if (test.width == master.width && test.height == master.height) {
        final unmatched = edgeJitterOnly(test, master, slack: slack);
        if (unmatched / (test.width * test.height) <= tolerance) return true;
      }
    }
    final error = await generateFailureOutput(result, golden, basedir);
    throw FlutterError(error);
  }
}

/// Makes `matchesGoldenFile` in the current test file tolerant of edge jitter (see
/// [TolerantGoldenComparator]). Call from `setUpAll`.
void useTolerantGoldens({double tolerance = TolerantGoldenComparator.defaultTolerance}) {
  final current = goldenFileComparator;
  if (current is LocalFileComparator) {
    goldenFileComparator = TolerantGoldenComparator(
      current.basedir.resolve('golden_test.dart'),
      tolerance: tolerance,
    );
  }
}

/// An image as straight RGBA bytes.
class RgbaImage {
  const RgbaImage(this.width, this.height, this.bytes);

  final int width;
  final int height;
  final Uint8List bytes;
}

/// Decodes PNG [bytes] into straight RGBA.
Future<RgbaImage> decodeRgba(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final rgba = RgbaImage(
    image.width,
    image.height,
    data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  image.dispose();
  codec.dispose();
  return rgba;
}

/// How many pixels of [a] and [b] (same size) differ by more than edge jitter.
///
/// A pixel that differs is forgiven when each channel of [a]'s pixel lies within the range
/// that [b]'s 3x3 neighborhood spans (widened by [slack]), and the other way round. A block
/// edge that moved by one pixel, or anti-aliasing that blended it differently, always passes
/// that test; a pixel that belongs to something that moved further, vanished or changed
/// color does not.
int edgeJitterOnly(RgbaImage a, RgbaImage b, {int slack = 6}) {
  assert(a.width == b.width && a.height == b.height);
  var unmatched = 0;
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      final at = (y * a.width + x) * 4;
      if (_same(a.bytes, b.bytes, at)) continue;
      if (_within(a.bytes, at, b, x, y, slack) && _within(b.bytes, at, a, x, y, slack)) continue;
      unmatched++;
    }
  }
  return unmatched;
}

bool _same(Uint8List a, Uint8List b, int at) =>
    a[at] == b[at] && a[at + 1] == b[at + 1] && a[at + 2] == b[at + 2] && a[at + 3] == b[at + 3];

/// Whether the pixel at [at] of [pixel] fits the range of [other]'s 3x3 neighborhood of
/// ([x], [y]), channel by channel.
bool _within(Uint8List pixel, int at, RgbaImage other, int x, int y, int slack) {
  for (var c = 0; c < 4; c++) {
    var lo = 255;
    var hi = 0;
    for (var ny = y - 1; ny <= y + 1; ny++) {
      if (ny < 0 || ny >= other.height) continue;
      for (var nx = x - 1; nx <= x + 1; nx++) {
        if (nx < 0 || nx >= other.width) continue;
        final v = other.bytes[(ny * other.width + nx) * 4 + c];
        if (v < lo) lo = v;
        if (v > hi) hi = v;
      }
    }
    final v = pixel[at + c];
    if (v < lo - slack || v > hi + slack) return false;
  }
  return true;
}
