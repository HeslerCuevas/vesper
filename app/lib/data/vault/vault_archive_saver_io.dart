import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Phones and desktops: the system save sheet (file_picker), which on Android and iOS also
/// offers the share targets, writes the file.
Future<bool> saveVaultArchive(String fileName, Uint8List bytes) async {
  final saved = await FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    mimeType: 'application/zip',
    dialogTitle: 'Save vault export',
  );
  return saved != null;
}
