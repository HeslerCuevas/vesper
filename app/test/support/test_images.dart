import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// A valid 1x1 PNG, for tests that only need "an image that decodes".
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

/// A small PNG of four colored bands, so a thumbnail golden shows real color (and its
/// desaturation as a card ages). Needs a real event loop: call it inside `runAsync`.
Future<Uint8List> bandedPng({int width = 160, int height = 120}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  const colors = [0xFF2A9D8F, 0xFFE9C46A, 0xFFE76F51, 0xFF264653];
  final band = width / colors.length;
  for (var i = 0; i < colors.length; i++) {
    canvas.drawRect(
      ui.Rect.fromLTWH(i * band, 0, band, height.toDouble()),
      ui.Paint()..color = ui.Color(colors[i]),
    );
  }
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
