import 'media_files.dart';

/// Web: no filesystem; media bytes go into the `media` table.
Future<MediaFileBackend?> defaultMediaFileBackend() async => null;
