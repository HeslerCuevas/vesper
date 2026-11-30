import '../../data/media/media_store.dart';
import 'playable_source.dart';

/// Bytes as a `data:` URI. Used where there is neither a filesystem nor a browser.
class DataUriPlayableResolver implements PlayableResolver {
  const DataUriPlayableResolver();

  @override
  Future<PlayableHandle> resolve(MediaStore media, String mediaId, String mime) async {
    final bytes = await media.read(mediaId);
    return PlayableHandle(Uri.dataFromBytes(bytes, mimeType: mime));
  }
}

PlayableResolver createPlayableResolver() => const DataUriPlayableResolver();
