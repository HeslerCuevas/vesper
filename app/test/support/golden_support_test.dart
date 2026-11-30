import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'golden_support.dart';

/// The golden comparator forgives one pixel of edge jitter and nothing else, so these
/// scenes pin down both halves: what must pass across Windows and Linux, and what must
/// still fail.
const _w = 64;
const _h = 40;

RgbaImage _scene({
  int left = 10,
  int width = 20,
  int top = 10,
  int height = 8,
  int fill = 0xEE,
  int gradient = 0,
}) {
  final bytes = Uint8List(_w * _h * 4);
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final inside = x >= left && x < left + width && y >= top && y < top + height;
      final v = inside ? fill : 0x12 + (gradient * y) ~/ _h;
      final at = (y * _w + x) * 4;
      bytes[at] = v;
      bytes[at + 1] = v;
      bytes[at + 2] = v;
      bytes[at + 3] = 0xFF;
    }
  }
  return RgbaImage(_w, _h, bytes);
}

void main() {
  final base = _scene();

  group('edge jitter that must pass', () {
    test('identical images', () => expect(edgeJitterOnly(base, _scene()), 0));

    test('a block edge one pixel to the left or right', () {
      expect(edgeJitterOnly(base, _scene(left: 11, width: 19)), 0);
      expect(edgeJitterOnly(base, _scene(width: 21)), 0);
    });

    test('a block edge one pixel up or down', () {
      expect(edgeJitterOnly(base, _scene(top: 9, height: 9)), 0);
      expect(edgeJitterOnly(base, _scene(height: 7)), 0);
    });
  });

  group('regressions that must fail', () {
    test('an element moved two pixels', () {
      expect(edgeJitterOnly(base, _scene(left: 12)), greaterThan(0));
      expect(edgeJitterOnly(base, _scene(top: 12)), greaterThan(0));
    });

    test('an element resized by two pixels', () {
      expect(edgeJitterOnly(base, _scene(width: 22)), greaterThan(0));
      expect(edgeJitterOnly(base, _scene(height: 6)), greaterThan(0));
    });

    test('an element recolored', () {
      expect(edgeJitterOnly(base, _scene(fill: 0x90)), greaterThan(0));
    });

    test('an element that is gone', () {
      expect(edgeJitterOnly(base, _scene(width: 0)), greaterThan(0));
    });

    test('a background wash that changes strength', () {
      expect(edgeJitterOnly(_scene(gradient: 10), _scene(gradient: 40)), greaterThan(0));
    });
  });
}
