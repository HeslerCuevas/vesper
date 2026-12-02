import 'package:vesper_core/vesper_core.dart';

/// How alike two Memory Echo digests must be to count as the same one: the share of memories
/// they have in common, out of all the memories either names.
const double echoSimilarity = 0.75;

/// [events] (newest first) with repeated Memory Echo digests folded into the newest of each
/// kind (spec 06, task 4.1).
///
/// A digest repeats an earlier one when it carries the same title and sentence, or when it
/// points at nearly the same memories (at least [echoSimilarity] of them shared). Without this,
/// every "Trigger Memory Echo" and every run on a later day that finds the same cluster would
/// stack another copy in the Notification Center. Other alerts are never touched, and nothing
/// is deleted: the folded digests stay in the vault, they are only not shown twice.
List<NotificationEvent> dedupeEchoes(List<NotificationEvent> events) {
  final kept = <NotificationEvent>[];
  for (final event in events) {
    if (event.type != NotificationType.resurfaceDigest) {
      kept.add(event);
      continue;
    }
    final repeat = kept.any(
      (other) => other.type == NotificationType.resurfaceDigest && _sameEcho(other, event),
    );
    if (!repeat) kept.add(event);
  }
  return kept;
}

bool _sameEcho(NotificationEvent a, NotificationEvent b) {
  if (_norm(a.title) == _norm(b.title) && _norm(a.contextLine) == _norm(b.contextLine)) {
    return true;
  }
  final x = {...?a.relatedCardIds};
  final y = {...?b.relatedCardIds};
  if (x.isEmpty || y.isEmpty) return false;
  final shared = x.intersection(y).length;
  final all = x.union(y).length;
  return shared / all >= echoSimilarity;
}

String _norm(String text) => text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
