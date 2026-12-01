import 'package:clock/clock.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';
import '../settings/settings_repository.dart';
import 'notification_repository.dart';

/// Memory Echo (spec 05, task 5): a gentle in-app nudge when three or more memories on one
/// topic were saved this week and none has been opened since.
///
/// It runs when the app starts and when it comes back to the foreground, and makes a digest at
/// most once every three days. The digest is an alert of type `resurface_digest` that stays in
/// the app: it is never sent as a push or a system notification (Requirement 7.3).
class EchoBuilder {
  EchoBuilder({
    required this._repository,
    required this._settings,
    required VesperDatabase database,
    required this._loadCards,
  }) : _db = database;

  final NotificationRepository _repository;
  final SettingsRepository _settings;
  final VesperDatabase _db;
  final Future<List<MemoryCard>> Function() _loadCards;

  /// A forced run looks back this far when the last week holds no cluster.
  static const Duration forcedLookback = Duration(days: 30);

  /// The ordinary run, for app start and resume: nothing when a digest was made less than 3
  /// days ago, or when no cluster qualifies. Returns the new digest alert, or null.
  Future<NotificationEvent?> runIfDue({DateTime? now}) async {
    final at = (now ?? clock.now()).toUtc();
    final last = DateTime.tryParse(await _settings.get(SettingKeys.lastEchoRun) ?? '');
    if (!EchoPlanner.isDue(lastRunAt: last, now: at)) return null;
    final digest = EchoPlanner.build(cards: await _loadCards(), threads: await _threads(), now: at);
    if (digest == null) return null;
    final event = await _store(digest, key: EchoPlanner.dayKey(at), at: at);
    if (event != null) await _settings.set(SettingKeys.lastEchoRun, at.toIso8601String());
    return event;
  }

  /// "Trigger Memory Echo" in the demo controls: the real builder, without the 3-day wait. It
  /// tries the strict rule first (this week, unopened); when nothing qualifies it widens to the
  /// last 30 days, then to opened memories too, so a short session always has something to
  /// show. Each call makes a new digest. Returns it, or null when the vault holds no cluster of
  /// three at all.
  Future<NotificationEvent?> forceRun({DateTime? now}) async {
    final at = (now ?? clock.now()).toUtc();
    final cards = await _loadCards();
    final threads = await _threads();
    final digest =
        EchoPlanner.build(cards: cards, threads: threads, now: at) ??
        EchoPlanner.build(cards: cards, threads: threads, now: at, within: forcedLookback) ??
        EchoPlanner.build(
          cards: cards,
          threads: threads,
          now: at,
          within: forcedLookback,
          requireUnopened: false,
        );
    if (digest == null) return null;
    return _store(
      digest,
      key: 'resurface_digest:forced:${Ulid.next(at: at)}',
      at: at,
    );
  }

  Future<NotificationEvent?> _store(
    EchoDigest digest, {
    required String key,
    required DateTime at,
  }) => _repository.insert(
    dedupeKey: key,
    type: NotificationType.resurfaceDigest,
    title: digest.title,
    contextLine: digest.contextLine,
    sourceCardId: digest.cardIds.first,
    relatedCardIds: digest.cardIds,
    at: at,
  );

  /// The threads between memories, as the clustering reads them: which two memories each joins.
  Future<List<MemoryThread>> _threads() async => [
    for (final r in await _db.select(_db.threads).get())
      MemoryThread(
        id: r.id,
        sourceCardId: r.aId,
        targetCardId: r.bId,
        relationshipType: r.type.contains('contradiction')
            ? RelationshipType.contradiction
            : r.type.contains('serendipity')
            ? RelationshipType.serendipity
            : RelationshipType.semanticLink,
        confidenceScore: r.confidence,
        createdAt: r.createdAt,
      ),
  ];
}
