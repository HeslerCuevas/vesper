import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:vesper_core/vesper_core.dart';

/// A file chosen by the user, read into memory.
class PickedFile {
  const PickedFile({required this.name, required this.bytes, required this.mime});

  final String name;
  final Uint8List bytes;

  /// Normalized MIME type.
  final String mime;
}

/// The system file picker (all platforms), behind an interface for tests.
abstract class FilePickerService {
  /// Images and PDFs. Empty when the user cancels.
  Future<List<PickedFile>> pick();
}

class SystemFilePicker implements FilePickerService {
  const SystemFilePicker();

  /// Types the capture bar accepts and the backend allowlists.
  static const extensions = ['png', 'jpg', 'jpeg', 'webp', 'gif', 'pdf'];

  @override
  Future<List<PickedFile>> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      dialogTitle: 'Add images or PDFs',
    );
    final out = <PickedFile>[];
    for (final f in files) {
      final bytes = await f.readAsBytes();
      out.add(PickedFile(name: f.name, bytes: bytes, mime: MediaMime.fromFileName(f.name)));
    }
    return out;
  }
}

/// Haptic feedback on phones only (Requirement 1.4). A no-op elsewhere and in tests.
abstract class Haptics {
  void recordingStarted();
  void sent();
  void cancelled();
}

class SystemHaptics implements Haptics {
  const SystemHaptics();

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void recordingStarted() {
    if (_supported) HapticFeedback.mediumImpact();
  }

  @override
  void sent() {
    if (_supported) HapticFeedback.lightImpact();
  }

  @override
  void cancelled() {
    if (_supported) HapticFeedback.selectionClick();
  }
}
