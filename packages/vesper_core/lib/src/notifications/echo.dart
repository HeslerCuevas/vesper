import 'package:meta/meta.dart';

import '../model/memory_card.dart';
import '../model/memory_thread.dart';
import 'notification_plan.dart';

/// One Memory Echo digest: a cluster of memories saved this week and not opened since
/// (spec 05, Requirement 7).
@immutable
final class EchoDigest {
  const EchoDigest({
    required this.cardIds,
    required this.title,
    required this.contextLine,
    this.topic,
    this.fromThread = false,
  });

  /// The memories, newest first.
  final List<String> cardIds;

  /// The topic they share, or null for a cluster found through its threads alone.
  final String? topic;

  /// Whether the cluster is a connected component of threads rather than a topic tag.
  final bool fromThread;

  /// "You saved 3 links about UI design this week".
  final String title;

  /// "Review them, or compile them into one document."
  final String contextLine;

  @override
  bool operator ==(Object other) =>
      other is EchoDigest &&
      other.title == title &&
      other.topic == topic &&
      other.fromThread == fromThread &&
      other.cardIds.length == cardIds.length &&
      Iterable<int>.generate(cardIds.length).every((i) => other.cardIds[i] == cardIds[i]);

  @override
  int get hashCode => Object.hash(title, topic, fromThread, Object.hashAll(cardIds));

  @override
  String toString() => 'EchoDigest($title, ${cardIds.length} cards)';
}

/// Finds the cluster worth a Memory Echo (spec 05, Requirement 7.1).
abstract final class EchoPlanner {
  /// A digest comes at most this often.
  static const Duration minGap = Duration(days: 3);

  /// Only memories saved within this long count.
  static const Duration window = Duration(days: 7);

  /// A cluster needs at least this many memories.
  static const int minCards = 3;

  /// The key of the digest made on [now]'s local day, so a second ordinary run that day
  /// stores nothing new.
  static String dayKey(DateTime now) {
    final l = now.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'resurface_digest:${l.year}-${two(l.month)}-${two(l.day)}';
  }

  /// Whether enough time has passed since the last digest at [lastRunAt].
  static bool isDue({required DateTime? lastRunAt, required DateTime now}) =>
      lastRunAt == null || now.difference(lastRunAt) >= minGap;

  /// A memory counts when it was saved within [window], has not been opened since it was
  /// saved, and is not about to dissolve.
  ///
  /// [within] and [requireUnopened] only ever loosen the demo's forced run; the ordinary
  /// run uses the defaults.
  static bool qualifies(
    MemoryCard card,
    DateTime now, {
    Duration? within,
    bool requireUnopened = true,
  }) =>
      !card.createdAt.isBefore(now.subtract(within ?? window)) &&
      !card.createdAt.isAfter(now) &&
      (!requireUnopened || !card.lastInteractedAt.isAfter(card.createdAt)) &&
      card.expiresAt == null;

  static String _norm(String tag) => tag.trim().toLowerCase();

  /// The best cluster of [cards] at [now]: the largest group of three or more qualifying
  /// memories that share a topic tag or sit in one thread-connected component. Ties go to
  /// the group with the newest memory, then to the label. Null when there is none.
  static EchoDigest? build({
    required Iterable<MemoryCard> cards,
    Iterable<MemoryThread> threads = const [],
    required DateTime now,
    Duration? within,
    bool requireUnopened = true,
  }) {
    final pool = {
      for (final c in cards)
        if (qualifies(c, now, within: within, requireUnopened: requireUnopened)) c.id: c,
    };
    if (pool.length < minCards) return null;

    final groups = <_Group>[];

    // By topic tag.
    final byTag = <String, Set<String>>{};
    final tagLabel = <String, String>{};
    for (final c in pool.values) {
      for (final tag in c.topicTags) {
        final key = _norm(tag);
        if (key.isEmpty) continue;
        (byTag[key] ??= {}).add(c.id);
        tagLabel.putIfAbsent(key, tag.trim);
      }
    }
    for (final MapEntry(:key, :value) in byTag.entries) {
      if (value.length >= minCards) groups.add(_Group(value, tagLabel[key]!, fromThread: false));
    }

    // By thread component.
    final parent = {for (final id in pool.keys) id: id};
    String find(String x) {
      var r = x;
      while (parent[r] != r) {
        r = parent[r]!;
      }
      var c = x;
      while (parent[c] != r) {
        final next = parent[c]!;
        parent[c] = r;
        c = next;
      }
      return r;
    }

    for (final t in threads) {
      if (!pool.containsKey(t.sourceCardId) || !pool.containsKey(t.targetCardId)) continue;
      final a = find(t.sourceCardId);
      final b = find(t.targetCardId);
      if (a != b) parent[a] = b;
    }
    final components = <String, Set<String>>{};
    for (final id in pool.keys) {
      (components[find(id)] ??= {}).add(id);
    }
    for (final members in components.values) {
      if (members.length < minCards) continue;
      groups.add(_Group(members, _topTag(members.map((id) => pool[id]!)), fromThread: true));
    }
    if (groups.isEmpty) return null;

    DateTime newest(_Group g) =>
        g.ids.map((id) => pool[id]!.createdAt).reduce((a, b) => a.isAfter(b) ? a : b);
    groups.sort((a, b) {
      final bySize = b.ids.length.compareTo(a.ids.length);
      if (bySize != 0) return bySize;
      final byNewest = newest(b).compareTo(newest(a));
      if (byNewest != 0) return byNewest;
      // A topic reads better than a bare thread cluster.
      if (a.fromThread != b.fromThread) return a.fromThread ? 1 : -1;
      return (a.label ?? '').compareTo(b.label ?? '');
    });

    final best = groups.first;
    final members = best.ids.map((id) => pool[id]!).toList()
      ..sort((a, b) {
        final c = b.createdAt.compareTo(a.createdAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    final formats = members.map(NotificationText.formatOf).toSet();
    final noun = formats.length == 1 ? _plural(formats.single) : 'memories';
    final n = members.length;
    final when = within == null ? 'this week' : 'recently';
    final title = best.label == null
        ? 'You saved $n $noun that belong together $when'
        : 'You saved $n $noun about ${best.label} $when';
    return EchoDigest(
      cardIds: [for (final m in members) m.id],
      topic: best.label,
      fromThread: best.fromThread && best.label == null,
      title: title,
      contextLine: 'Review them, or compile them into one document.',
    );
  }

  static String _plural(String format) => '${format}s';

  static String? _topTag(Iterable<MemoryCard> members) {
    final counts = <String, int>{};
    final label = <String, String>{};
    for (final c in members) {
      for (final tag in c.topicTags) {
        final key = _norm(tag);
        if (key.isEmpty) continue;
        counts[key] = (counts[key] ?? 0) + 1;
        label.putIfAbsent(key, tag.trim);
      }
    }
    // A tag that only one memory carries says nothing about the cluster.
    counts.removeWhere((_, n) => n < 2);
    if (counts.isEmpty) return null;
    final best = counts.entries.reduce((a, b) {
      if (a.value != b.value) return a.value > b.value ? a : b;
      return a.key.compareTo(b.key) <= 0 ? a : b;
    });
    return label[best.key];
  }
}

final class _Group {
  _Group(this.ids, this.label, {required this.fromThread});

  final Set<String> ids;
  final String? label;
  final bool fromThread;
}
