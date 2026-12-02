import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../contradictions/contradiction_providers.dart';
import 'quiet_timestamp.dart';

/// The three views of the stream. Nothing is archived away: these only choose which
/// memories are in front.
enum StreamTab {
  today('Today'),
  all('All memories'),
  pinned('Pinned');

  const StreamTab(this.label);

  final String label;
}

class StreamTabController extends Notifier<StreamTab> {
  /// A first run opens on All memories: the Guest Vault is a spread of ages, and Today would
  /// show only the newest few of them (spec 06, Requirement 4.2).
  @override
  StreamTab build() =>
      ref.read(settingsProvider).welcomeDismissed ? StreamTab.today : StreamTab.all;

  void select(StreamTab tab) => state = tab;
}

final streamTabProvider = NotifierProvider<StreamTabController, StreamTab>(StreamTabController.new);

/// Cards that belong to [tab], newest first. Pure, so it can be tested without a UI.
List<MemoryCard> cardsForTab(List<MemoryCard> cards, StreamTab tab, DateTime now) {
  final selected = switch (tab) {
    StreamTab.today => cards.where((c) => isSameLocalDay(c.createdAt, now)),
    StreamTab.all => cards,
    StreamTab.pinned => cards.where((c) => c.isPinned),
  };
  return selected.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

/// A lane above the stream: cards that sit near the top for a reason (spec 03, 6.1 and 7.1).
enum StreamLane {
  expiring('Expiring'),
  pinned('Pinned');

  const StreamLane(this.label);

  final String label;
}

/// The cards of the selected tab, split into the lanes that float above the stream and the
/// rest, in the order they appear on screen.
@immutable
class StreamLanes {
  const StreamLanes({this.expiring = const [], this.pinned = const [], this.rest = const []});

  /// Cards with an expiry, soonest first. Shown on Today and All memories.
  final List<MemoryCard> expiring;

  /// Pinned cards that do not expire, newest first. Shown on All memories; the Pinned tab
  /// lists them itself.
  final List<MemoryCard> pinned;

  /// Everything else, newest first.
  final List<MemoryCard> rest;

  /// Every card in on-screen order: the arrow keys step through this.
  List<MemoryCard> get ordered => [...expiring, ...pinned, ...rest];

  List<MemoryCard> of(StreamLane lane) => switch (lane) {
    StreamLane.expiring => expiring,
    StreamLane.pinned => pinned,
  };
}

/// Splits [cards] for [tab] into lanes and the rest. Pure, so it can be tested without a UI.
///
/// - **Expiring** floats on Today and All memories: every card with an expiresAt, soonest
///   first, whatever its age. A pinned card that expires stays here (pinning never cancels
///   an expiry).
/// - **Pinned** floats on All memories: pinned cards without an expiry, newest first. The
///   Pinned tab shows every pinned card in the stream itself, with no lanes.
/// - A card is in exactly one place.
StreamLanes lanesFor(List<MemoryCard> cards, StreamTab tab, DateTime now) {
  final inTab = cardsForTab(cards, tab, now);
  if (tab == StreamTab.pinned) return StreamLanes(rest: inTab);

  final expiring = cards.where((c) => c.expiresAt != null).toList()
    ..sort((a, b) {
      final byTime = a.expiresAt!.compareTo(b.expiresAt!);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  final pinned = tab == StreamTab.all
      ? (cards.where((c) => c.isPinned && c.expiresAt == null).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
      : <MemoryCard>[];
  final taken = {
    for (final c in [...expiring, ...pinned]) c.id,
  };
  return StreamLanes(
    expiring: expiring,
    pinned: pinned,
    rest: [
      for (final c in inTab)
        if (!taken.contains(c.id)) c,
    ],
  );
}

/// The lanes and stream of the selected tab.
final streamLanesProvider = Provider<AsyncValue<StreamLanes>>((ref) {
  final tab = ref.watch(streamTabProvider);
  final now = ref.watch(nowProvider);
  final welcome = ref.watch(welcomeVisibleProvider);
  final contradictions = welcome && tab == StreamTab.all
      ? ref.watch(contradictionBadgesProvider.select((m) => m.keys.toSet()))
      : const <String>{};
  return ref
      .watch(allCardsProvider)
      .whenData(
        (cards) => welcome && tab == StreamTab.all
            ? showcaseLanes(cards, now, contradictionIds: contradictions)
            : lanesFor(cards, tab, now),
      );
});

/// Whether the first-run welcome strip is up: not dismissed yet, and the vault has a memory.
final welcomeVisibleProvider = Provider<bool>((ref) {
  final dismissed = ref.watch(settingsProvider.select((s) => s.welcomeDismissed));
  if (dismissed) return false;
  return ref.watch(allCardsProvider.select((a) => a.value?.isNotEmpty ?? false));
});

/// The stream of a first run (spec 06, Requirement 4.2): one flat grid, no lanes, ordered so
/// that the first screen already shows what Vesper does. In order, the memory about to
/// expire (its ember), a voice note (its waveform), a memory that carries a contradiction
/// badge, and one that has begun to fade into the mist. The rest follow, newest first. Every
/// card is still in the stream exactly once; dismissing the strip puts the order back.
StreamLanes showcaseLanes(
  List<MemoryCard> cards,
  DateTime now, {
  Set<String> contradictionIds = const {},
}) {
  final newestFirst = cardsForTab(cards, StreamTab.all, now);
  final picked = <MemoryCard>[];
  void pick(bool Function(MemoryCard c) test, {int? at}) {
    final found = newestFirst.where((c) => !picked.contains(c)).where(test).firstOrNull;
    if (found == null) return;
    if (at != null && at <= picked.length) {
      picked.insert(at, found);
    } else {
      picked.add(found);
    }
  }

  bool fading(MemoryCard c) =>
      !c.isPinned &&
      c.expiresAt == null &&
      Decay.prominence(lastInteractedAt: c.lastInteractedAt, isPinned: false, now: now) < 0.9;

  // The ember first, then the voice note: row one. The contradiction badge and a fading
  // memory: row two.
  pick((c) => c.expiresAt != null);
  pick((c) => c.expiresAt == null && c.modalities.contains(Modality.audio));
  pick((c) => c.expiresAt == null && contradictionIds.contains(c.id));
  pick(fading);
  final taken = {for (final c in picked) c.id};
  return StreamLanes(
    rest: [
      ...picked,
      for (final c in newestFirst)
        if (!taken.contains(c.id)) c,
    ],
  );
}

/// The cards of the selected tab in on-screen order: expiring, pinned, then the rest.
final visibleCardsProvider = Provider<AsyncValue<List<MemoryCard>>>(
  (ref) => ref.watch(streamLanesProvider).whenData((lanes) => lanes.ordered),
);

/// Which lanes the user has folded away. Lanes start open; this is only for the session.
class LaneCollapseController extends Notifier<Set<StreamLane>> {
  @override
  Set<StreamLane> build() => const {};

  void toggle(StreamLane lane) =>
      state = state.contains(lane) ? ({...state}..remove(lane)) : {...state, lane};
}

final laneCollapseProvider = NotifierProvider<LaneCollapseController, Set<StreamLane>>(
  LaneCollapseController.new,
);

/// One card, re-emitted when it changes.
final cardProvider = StreamProvider.family<MemoryCard?, String>(
  (ref, id) => ref.watch(cardRepositoryProvider).watch(id),
);
