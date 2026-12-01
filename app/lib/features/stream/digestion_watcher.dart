import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../services/sound/sound_engine.dart';

/// Called once for each card that moves from "Divining..." to indexed. This is the hook
/// the crystal chime hangs on (spec 02 task 3.2, spec 06 task 2.3). It plays the chime only
/// while the Sound setting is on.
final indexedHookProvider = Provider<void Function(MemoryCard card)>(
  (ref) => (card) {
    if (ref.read(settingsProvider).audioOn) ref.read(soundEngineProvider).play(Sfx.chime);
  },
);

/// Watches the stream of cards and fires [indexedHookProvider] on each divining to
/// indexed transition it sees. A card that is already indexed when the app opens, or
/// arrives indexed (the Guest Vault), never fires it.
final digestionWatcherProvider = Provider<void>((ref) {
  final waiting = <String>{};
  ref.listen<AsyncValue<List<MemoryCard>>>(allCardsProvider, (previous, next) {
    final cards = next.value;
    if (cards == null) return;
    for (final card in cards) {
      switch (card.digestion.status) {
        case DigestionStatus.divining:
          waiting.add(card.id);
        case DigestionStatus.indexed:
          if (waiting.remove(card.id)) ref.read(indexedHookProvider)(card);
        case DigestionStatus.failed:
          waiting.remove(card.id);
      }
    }
    // A card dissolved or deleted while waiting is forgotten.
    waiting.retainAll(cards.map((c) => c.id));
  }, fireImmediately: true);
});
