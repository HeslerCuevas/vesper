import 'dart:io';

import '../../data/media/media_store.dart';
import 'playable_source.dart';

/// The stored file itself on mobile (a `file:` URI, so a 10 minute recording is never
/// copied into memory), or a `data:` URI when the original lives in the database.
class IoPlayableResolver implements PlayableResolver {
  const IoPlayableResolver();

  @override
  Future<PlayableHandle> resolve(MediaStore media, String mediaId, String mime) async {
    final path = await media.localPath(mediaId);
    if (path != null && File(path).existsSync()) return PlayableHandle(Uri.file(path));
    final bytes = await media.read(mediaId);
    return PlayableHandle(Uri.dataFromBytes(bytes, mimeType: mime));
  }
}

PlayableResolver createPlayableResolver() => const IoPlayableResolver();
