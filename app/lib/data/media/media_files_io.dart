import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'media_files.dart';

/// Stores originals as files in the app support directory (never cache: the OS
/// may evict caches, and GR-04 forbids losing originals).
class IoMediaFileBackend implements MediaFileBackend {
  IoMediaFileBackend(this.root);

  final Directory root;

  @override
  Future<String> write(String name, Uint8List bytes) async {
    await root.create(recursive: true);
    final file = File(p.join(root.path, name));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<Uint8List> read(String path) => File(path).readAsBytes();

  @override
  Future<void> delete(String path) async {
    final file = File(path);
    if (file.existsSync()) await file.delete();
  }
}

Future<MediaFileBackend?> defaultMediaFileBackend() async {
  final support = await getApplicationSupportDirectory();
  return IoMediaFileBackend(Directory(p.join(support.path, 'vesper_media')));
}
