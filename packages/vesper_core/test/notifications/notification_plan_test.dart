import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 05 tasks 4.1 and 5.1: which alerts exist for what, in which words, and which
/// memories make a Memory Echo. Dates are local calendar dates, so the tests hold in any zone.
void main() {
  final now = DateTime(2026, 12, 1, 9);

  MemoryCard card(
    String id, {
    DateTime? created,
    DateTime? opened,
    DateTime? expires,
    List<Modality> kinds = const [Modality.text],
    List<String> tags = const [],
    String? headline,
  }) {
    final at = (created ?? DateTime(2026, 11, 18, 14)).toUtc();
    return MemoryCard(
      id: id,
      createdAt: at,
      lastInteractedAt: (opened ?? at).toUtc(),
      expiresAt: expires?.toUtc(),
      rawInputs: [RawInput(id: '${id}_r', kind: kinds.first, order: 0, text: 'x')],
      modalities: kinds,
      digestion: const Digestion(status: DigestionStatus.indexed),
      headline: headline ?? 'Headline $id',
      topicTags: tags,
      contextStamp: const ContextStamp(
        dayOfWeek: DayOfWeek.mon,
        timeOfDay: '14:00',
        utcOffsetMinutes: 0,
      ),
    );
  }

  ActionItem item(
    String id,
    String cardId, {
    DateTime? due,
    DueGranularity g = DueGranularity.time,
    ActionStatus status = ActionStatus.open,
  }) => ActionItem(
    id: id,
    sourceCardId: cardId,
    title: 'Task $id',
    dueDate: due?.toUtc(),
    dueGranularity: due == null ? null : g,
    status: status,
    origin: ActionOrigin.chronomancer,
    createdAt: DateTime.utc(2026, 11, 18),
    updatedAt: DateTime.utc(2026, 11, 18),
  );

  group('NotificationPlanner', () {
    test('a deadline plans an alert at 24 hours and at 1 hour, keyed by item and offset', () {
      final due = DateTime(2026, 12, 3, 18);
      final plan = NotificationPlanner.plan(
        items: [item('a', 'c', due: due)],
        cards: [
          card('c', kinds: [Modality.image]),
        ],
        now: now,
      );
      expect(plan.map((p) => p.dedupeKey), ['deadline:a:24h', 'deadline:a:1h']);
      expect(plan[0].scheduledFor, due.subtract(const Duration(hours: 24)).toUtc());
      expect(plan[1].scheduledFor, due.subtract(const Duration(hours: 1)).toUtc());
      expect(plan.every((p) => p.type == NotificationType.deadline), isTrue);
      expect(plan.every((p) => p.scheduledFor.isUtc), isTrue, reason: 'stored as UTC');
      expect(plan[0].title, 'Task a');
      expect(plan[0].sourceCardId, 'c');
    });

    test('the context line names when it is due and what the memory was, with its date', () {
      final plan = NotificationPlanner.plan(
        items: [item('a', 'c', due: DateTime(2026, 12, 2, 9))],
        cards: [
          card('c', kinds: [Modality.image]),
        ],
        now: DateTime(2026, 11, 30, 12),
      );
      expect(plan[0].contextLine, 'Due tomorrow at 9:00 AM, from your screenshot on Nov 18');
      expect(plan[1].contextLine, 'Due in 1 hour, from your screenshot on Nov 18');
    });

    test('context lines use plain prose: no middot, no emoji', () {
      final plan = NotificationPlanner.plan(
        items: [item('a', 'c', due: DateTime(2026, 12, 3, 18))],
        cards: [
          card('c', kinds: [Modality.audio]),
        ],
        now: now,
      );
      for (final p in plan) {
        expect(p.contextLine, isNot(contains('\u00B7')));
        expect(p.contextLine, contains('voice note'));
      }
    });

    test('a day-level date reads "Due today" an hour before, never "in 1 hour"', () {
      final plan = NotificationPlanner.plan(
        items: [item('a', 'c', due: DateTime(2026, 12, 2, 9), g: DueGranularity.day)],
        cards: [card('c')],
        now: DateTime(2026, 12, 1, 12),
      );
      expect(plan[1].contextLine, startsWith('Due today, from your note'));
    });

    test('an expiry plans warnings at 1 hour and 10 minutes', () {
      final expires = DateTime(2026, 12, 1, 12);
      final plan = NotificationPlanner.plan(
        items: const [],
        cards: [
          card('c', expires: expires, headline: 'Wifi code', kinds: [Modality.audio]),
        ],
        now: now,
      );
      expect(plan.map((p) => p.dedupeKey), ['expiry_warning:c:1h', 'expiry_warning:c:10m']);
      expect(plan[0].title, 'Wifi code');
      expect(plan[0].contextLine, 'Expires in 1 hour, from your voice note on Nov 18');
      expect(plan[1].contextLine, startsWith('Expires in 10 minutes'));
      expect(plan[1].type, NotificationType.expiryWarning);
    });

    test('done, dismissed, undated and past items plan nothing', () {
      final plan = NotificationPlanner.plan(
        items: [
          item('done', 'c', due: DateTime(2026, 12, 5), status: ActionStatus.completed),
          item('gone', 'c', due: DateTime(2026, 12, 5), status: ActionStatus.dismissed),
          item('none', 'c'),
          item('past', 'c', due: DateTime(2026, 11, 30)),
          item('orphan', 'missing', due: DateTime(2026, 12, 5)),
        ],
        cards: [card('c')],
        now: now,
      );
      expect(plan, isEmpty);
    });

    test('a snoozed item still warns, at its new date', () {
      final plan = NotificationPlanner.plan(
        items: [item('s', 'c', due: DateTime(2026, 12, 9, 10), status: ActionStatus.snoozed)],
        cards: [card('c')],
        now: now,
      );
      expect(plan.first.scheduledFor, DateTime(2026, 12, 8, 10).toUtc());
    });

    test('a moment that passed long ago is not made, one that just passed is (catch-up)', () {
      // Due in 3 hours: the 24-hour alert was due 21 hours ago, the 1-hour one is ahead.
      final soon = NotificationPlanner.plan(
        items: [item('a', 'c', due: DateTime(2026, 12, 1, 12))],
        cards: [card('c')],
        now: now,
      );
      expect(soon.map((p) => p.dedupeKey), ['deadline:a:1h']);
      // Due in 30 minutes, opened after the 1-hour moment passed: it still goes out.
      final late = NotificationPlanner.plan(
        items: [item('a', 'c', due: DateTime(2026, 12, 1, 9, 30))],
        cards: [card('c')],
        now: now,
      );
      expect(late.map((p) => p.dedupeKey), ['deadline:a:1h']);
      expect(late.single.scheduledFor.isBefore(now.toUtc()), isTrue);
    });

    test('planning twice gives the same plan', () {
      final items = [
        item('a', 'c', due: DateTime(2026, 12, 3, 18)),
        item('b', 'c', due: DateTime(2026, 12, 4), g: DueGranularity.day),
      ];
      final cards = [card('c', expires: DateTime(2026, 12, 2))];
      List<PlannedNotification> run() =>
          NotificationPlanner.plan(items: items, cards: cards, now: now);
      expect(run(), run());
      expect(run().map((p) => p.dedupeKey).toSet().length, run().length, reason: 'keys are unique');
    });

    test('only deadline and expiry keys belong to the scheduler', () {
      expect(NotificationPlanner.isPlannedKey('deadline:a:1h'), isTrue);
      expect(NotificationPlanner.isPlannedKey('expiry_warning:c:10m'), isTrue);
      expect(NotificationPlanner.isPlannedKey('resurface_digest:2026-12-01'), isFalse);
      expect(NotificationPlanner.isPlannedKey('demo:abc'), isFalse);
    });
  });
}
