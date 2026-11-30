import 'dart:typed_data';

/// No browser audio decoder here (mobile and VM tests). The peaks service reads PCM WAV
/// itself and otherwise falls back to a deterministic envelope.
Future<Uint8List?> decodePeaks(Uint8List bytes, String mime) async => null;
