import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../data/media/peaks_service.dart';
import '../stream/card_view_model.dart';

/// Computes and stores peak envelopes (spec 03, task 3.1). Overridden in tests with a fake
/// decoder.
final peaksServiceProvider = Provider<PeaksService>(
  (ref) => PeaksService(ref.watch(mediaStoreProvider)),
);

/// The whole-recording envelope of [mediaId] in `[0, 1]`, or null when it has none.
final mediaPeaksProvider = FutureProvider.autoDispose.family<List<double>?, String>((
  ref,
  mediaId,
) async {
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(const Duration(seconds: 60), link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  final bytes = await ref.watch(peaksServiceProvider).peaksFor(mediaId);
  return bytes == null ? null : PeakEnvelope.toUnit(bytes);
});

/// While an envelope is still being read: one resting bar, drawn as a quiet flat line.
const List<double> restingPeaks = [0.0];

/// The envelope a voice card draws: its recording's, cut to its slice for a Brain Dump child.
/// A card without a stored original (or not yet loaded) draws the resting line.
final cardPeaksProvider = Provider.autoDispose.family<List<double>, String>((ref, cardId) {
  final voice = ref.watch(cardViewModelProvider(cardId).select((vm) => vm?.voice));
  final mediaId = voice?.mediaId;
  if (voice == null || mediaId == null) return restingPeaks;
  final all = ref.watch(mediaPeaksProvider(mediaId)).value;
  if (all == null || all.isEmpty) return restingPeaks;
  final slice = voice.slice;
  final total = voice.durationSec;
  if (slice == null || total == null) return all;
  return PeakEnvelope.slice(all, startSec: slice.startSec, endSec: slice.endSec, totalSec: total);
});
