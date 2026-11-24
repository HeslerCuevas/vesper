import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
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
  @override
  StreamTab build() => StreamTab.today;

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

/// The cards of the selected tab.
final visibleCardsProvider = Provider<AsyncValue<List<MemoryCard>>>((ref) {
  final tab = ref.watch(streamTabProvider);
  final now = ref.watch(nowProvider);
  return ref.watch(allCardsProvider).whenData((cards) => cardsForTab(cards, tab, now));
});

/// One card, re-emitted when it changes.
final cardProvider = StreamProvider.family<MemoryCard?, String>(
  (ref, id) => ref.watch(cardRepositoryProvider).watch(id),
);
