import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// The original bytes of a stored media item, for thumbnails and the zoomable viewer.
///
/// Kept alive for a short while after the last listener goes away, so a card that scrolls
/// off and back on screen does not read (and decode) its image again.
final mediaBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, id) {
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(const Duration(seconds: 45), link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  return ref.watch(mediaStoreProvider).read(id);
});
