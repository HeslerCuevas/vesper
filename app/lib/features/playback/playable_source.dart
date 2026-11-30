import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/media/media_store.dart';
import 'playable_source_stub.dart'
    if (dart.library.io) 'playable_source_io.dart'
    if (dart.library.js_interop) 'playable_source_web.dart'
    as platform;

/// An address the player can open for one original, and how to let go of it.
class PlayableHandle {
  const PlayableHandle(this.uri, [this.onDispose]);

  final Uri uri;
  final void Function()? onDispose;

  void dispose() => onDispose?.call();
}

/// Turns a stored original into an address `just_audio` can open, without ever rewriting
/// the original (GR-04): a `file:` URI on mobile, a Blob object URL in the browser, and a
/// `data:` URI where neither exists (tests, desktop).
abstract class PlayableResolver {
  Future<PlayableHandle> resolve(MediaStore media, String mediaId, String mime);
}

final playableResolverProvider = Provider<PlayableResolver>(
  (ref) => platform.createPlayableResolver(),
);
