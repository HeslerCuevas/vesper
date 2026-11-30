import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/serendipity/serendipity_service.dart';

final serendipityServiceProvider = Provider<SerendipityService>(
  (ref) => SerendipityService(ref.watch(databaseProvider), ref.watch(settingsRepositoryProvider)),
);

/// Today's Serendipity pairing (spec 04, task 10.2): drawn once per local day, drawn again at
/// "Shuffle again", and null while nothing qualifies (a young vault has no old memories yet).
class SerendipityNotifier extends AsyncNotifier<SerendipityToday?> {
  @override
  Future<SerendipityToday?> build() {
    // A new day, or a memory that was added or removed, may change what can be paired.
    ref.watch(nowProvider.select(SerendipityService.dayKey));
    ref.watch(allCardsProvider.select((cards) => cards.value?.length));
    return ref.read(serendipityServiceProvider).ensureToday(now: clock.now());
  }

  /// Picks another pair at once. Returns false when no other pair qualifies.
  Future<bool> shuffleAgain() async {
    final next = await ref.read(serendipityServiceProvider).shuffleAgain(now: clock.now());
    if (next == null) return false;
    state = AsyncData(next);
    return true;
  }
}

final serendipityProvider = AsyncNotifierProvider<SerendipityNotifier, SerendipityToday?>(
  SerendipityNotifier.new,
);

/// Whether a pairing waits on the shore of the Astral Sea as a bottle.
final serendipityBottleVisibleProvider = Provider<bool>(
  (ref) => ref.watch(serendipityProvider).value != null,
);
