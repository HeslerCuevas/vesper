import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../data/media/media_store.dart';
import 'playable_source.dart';

/// A Blob object URL over the stored bytes. The URL is revoked when playback lets go, so
/// the browser does not hold a copy of every recording that was ever played.
class BlobPlayableResolver implements PlayableResolver {
  const BlobPlayableResolver();

  @override
  Future<PlayableHandle> resolve(MediaStore media, String mediaId, String mime) async {
    final bytes = await media.read(mediaId);
    final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
    final url = web.URL.createObjectURL(blob);
    return PlayableHandle(Uri.parse(url), () => web.URL.revokeObjectURL(url));
  }
}

PlayableResolver createPlayableResolver() => const BlobPlayableResolver();
