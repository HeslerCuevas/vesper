import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Phones and desktops: the system save sheet (file_picker), which on Android and iOS also offers
/// the share targets, writes the file.
Future<bool> saveMarkdownFile(String fileName, String markdown) async {
  final saved = await FilePicker.saveFile(
    fileName: fileName,
    bytes: Uint8List.fromList(utf8.encode(markdown)),
    mimeType: 'text/markdown',
    dialogTitle: 'Save notes',
  );
  return saved != null;
}
