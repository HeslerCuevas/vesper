import 'dart:typed_data';

import 'media_files_stub.dart' if (dart.library.io) 'media_files_io.dart' as platform;

/// Where original media bytes live outside the database (mobile filesystem).
abstract interface class MediaFileBackend {
  /// Writes [bytes] under [name] and returns the stored path.
  Future<String> write(String name, Uint8List bytes);

  Future<Uint8List> read(String path);

  Future<void> delete(String path);
}

/// The filesystem backend on platforms that have one (Android, iOS, desktop
/// tests), or `null` on the web, where media is stored as blobs in the database.
Future<MediaFileBackend?> defaultMediaFileBackend() => platform.defaultMediaFileBackend();
