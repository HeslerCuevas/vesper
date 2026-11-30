import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

/// Saves an original (an image, a recording, a PDF) byte for byte (spec 03, 2.5).
abstract class OriginalSaver {
  /// Saves [bytes] as [fileName]. False when the user cancelled.
  Future<bool> save({required String fileName, required Uint8List bytes, required String mime});
}

/// `file_picker`'s save dialog: a download in the browser, a system save sheet on phones.
class SystemOriginalSaver implements OriginalSaver {
  const SystemOriginalSaver();

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mime,
  }) async {
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mime,
      dialogTitle: 'Download original',
    );
    return saved != null;
  }
}

final originalSaverProvider = Provider<OriginalSaver>((ref) => const SystemOriginalSaver());

/// The name an original is saved under: the name it came in with, else a plain one built
/// from its kind and type ("Voice note.webm").
String originalFileName(RawInput input) {
  final given = input.fileName?.trim();
  if (given != null && given.isNotEmpty) return given;
  final mime = input.mime ?? 'application/octet-stream';
  final ext = MediaMime.extensionFor(mime);
  final base = switch (input.kind) {
    Modality.audio => 'Voice note',
    Modality.image => 'Picture',
    _ => 'Original',
  };
  return '$base.$ext';
}
