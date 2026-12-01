import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 05 tasks 2.2 and 2.4: grouping and calendar placement, across midnight and across a
/// daylight-saving change. All dates are local calendar dates, so the tests hold in any zone.
void main() {
  ActionItem item(
    String id, {
    DateTime? due,
    DueGranularity granularity = DueGranularity.day,
    ActionStatus status = ActionStatus.open,
    DateTime? completedAt,
    DateTime? created,
    List<MicroStep> steps = const [],
  }) => ActionItem(
    id: id,
    sourceCardId: 'card',
    title: id,
    dueDate: due?.toUtc(),
    dueGranularity: due == null ? null : granularity,
    status: status,
    snoozedUntil: status == ActionStatus.snoozed ? due?.toUtc() : null,
    completedAt: completedAt?.toUtc(),
    microSteps: steps,
    isGoal: steps.isNotEmpty,
    origin: ActionOrigin.scribe,
    createdAt: (created ?? DateTime(2026, 11, 1)).toUtc(),
    updatedAt: DateTime.utc(2026, 11, 1),
  );

  group('TodoGroups', () {
    final noon = DateTime(2026, 11, 30, 12);

    test('splits open items into Today, Upcoming and Someday', () {
      final groups = TodoGroups.of([
        item('overdue', due: DateTime(2026, 11, 27)),
        item('today_day', due: DateTime(2026, 11, 30)),
        item('today_late', due: DateTime(2026, 11, 30, 21), granularity: DueGranularity.time),
        item('tomorrow', due: DateTime(2026, 12, 1)),
        item('next_month', due: DateTime(2027, 1, 9)),
        item('undated'),
        item('snoozed_ahead', due: DateTime(2026, 12, 7), status: ActionStatus.snoozed),
      ], now: noon);
      expect(groups.today.map((i) => i.id), ['overdue', 'today_day', 'today_late']);
      expect(groups.upcoming.map((i) => i.id), ['tomorrow', 'snoozed_ahead', 'next_month']);
      expect(groups.someday.map((i) => i.id), ['undated']);
      expect(groups.openCount, 7);
    });

    test('sorts by due date, then by creation time, then by id', () {
      final due = DateTime(2026, 12, 5);
      final groups = TodoGroups.of([
        item('c', due: due, created: DateTime(2026, 11, 3)),
        item('b', due: due, created: DateTime(2026, 11, 2)),
        item('a', due: due, created: DateTime(2026, 11, 2)),
        item('early', due: DateTime(2026, 12, 2)),
        item('s2', created: DateTime(2026, 11, 9)),
        item('s1', created: DateTime(2026, 11, 8)),
      ], now: noon);
      expect(groups.upcoming.map((i) => i.id), ['early', 'a', 'b', 'c']);
      expect(groups.someday.map((i) => i.id), ['s1', 's2']);
    });

    test('Done today holds items completed today, newest first, and nothing dismissed', () {
      final groups = TodoGroups.of([
        item('done_early', status: ActionStatus.completed, completedAt: DateTime(2026, 11, 30, 8)),
        item('done_late', status: ActionStatus.completed, completedAt: DateTime(2026, 11, 30, 11)),
        item(
          'done_yesterday',
          status: ActionStatus.completed,
          completedAt: DateTime(2026, 11, 29, 23, 59),
        ),
        item('gone', status: ActionStatus.dismissed),
      ], now: noon);
      expect(groups.doneToday.map((i) => i.id), ['done_late', 'done_early']);
      expect(groups.openCount, 0);
      expect(groups.today, isEmpty);
    });

    test('lists scheduled micro-steps of open goals under Today and Upcoming, in time order', () {
      MicroStep step(String id, DateTime? slot, {bool done = false}) =>
          MicroStep(id: id, title: id, scheduledSlot: slot?.toUtc(), completed: done);
      final groups = TodoGroups.of([
        item(
          'goal',
          steps: [
            step('later', DateTime(2026, 12, 2, 9)),
            step('now', DateTime(2026, 11, 30, 15)),
            step('missed', DateTime(2026, 11, 29, 9)),
            step('done', DateTime(2026, 11, 30, 16), done: true),
            step('unplaced', null),
          ],
        ),
        item(
          'finished',
          status: ActionStatus.completed,
          completedAt: DateTime(2026, 11, 30, 8),
          steps: [step('ghost', DateTime(2026, 11, 30, 18))],
        ),
      ], now: noon);
      expect(groups.todaySteps.map((e) => e.step!.id), ['missed', 'now']);
      expect(groups.upcomingSteps.map((e) => e.step!.id), ['later']);
      expect(groups.openCount, 4, reason: 'the goal, plus three scheduled steps');
      expect(groups.isEmpty, isFalse);
    });

    test('rolls over at local midnight', () {
      final items = [
        item('tomorrow', due: DateTime(2026, 12, 1)),
        item('done', status: ActionStatus.completed, completedAt: DateTime(2026, 11, 30, 20)),
      ];
      final before = TodoGroups.of(items, now: DateTime(2026, 11, 30, 23, 59));
      expect(before.upcoming.map((i) => i.id), ['tomorrow']);
      expect(before.doneToday.map((i) => i.id), ['done']);
      final after = TodoGroups.of(items, now: DateTime(2026, 12, 1, 0, 0, 1));
      expect(after.today.map((i) => i.id), ['tomorrow']);
      expect(after.upcoming, isEmpty);
      expect(after.doneToday, isEmpty, reason: 'yesterday is no longer "Done today"');
    });

    test('is the same on the day a daylight-saving change makes 23 or 25 hours long', () {
      for (final day in [DateTime(2026, 3, 8), DateTime(2026, 3, 29), DateTime(2026, 11, 1)]) {
        final due = DateTime(day.year, day.month, day.day + 1);
        final groups = TodoGroups.of([
          item('next', due: due),
        ], now: DateTime(day.year, day.month, day.day, 12));
        expect(groups.upcoming.map((i) => i.id), ['next'], reason: '$day');
        final next = TodoGroups.of([
          item('next', due: due),
        ], now: DateTime(day.year, day.month, day.day + 1, 0, 30));
        expect(next.today.map((i) => i.id), ['next'], reason: '$day');
      }
    });
  });

  group('CalendarIndex', () {
    final now = DateTime(2026, 11, 30, 12);

    test('puts open and snoozed items on their due day, in time order', () {
      final days = CalendarIndex.byDay([
        item('late', due: DateTime(2026, 12, 2, 18), granularity: DueGranularity.time),
        item('allday', due: DateTime(2026, 12, 2)),
        item('early', due: DateTime(2026, 12, 2, 9), granularity: DueGranularity.time),
        item('snoozed', due: DateTime(2026, 12, 9), status: ActionStatus.snoozed),
        item('done', due: DateTime(2026, 12, 2), status: ActionStatus.completed),
        item('gone', due: DateTime(2026, 12, 2), status: ActionStatus.dismissed),
        item('undated'),
      ], now: now);
      expect(days.keys, containsAll([DateTime(2026, 12, 2), DateTime(2026, 12, 9)]));
      expect(days[DateTime(2026, 12, 2)]!.map((e) => e.item.id), ['allday', 'early', 'late']);
      expect(days[DateTime(2026, 12, 9)]!.single.item.id, 'snoozed');
      expect(days.length, 2);
    });

    test('marks overdue and next-24-hours items urgent, and the rest upcoming', () {
      final days = CalendarIndex.byDay([
        item('overdue', due: DateTime(2026, 11, 20)),
        item('tonight', due: DateTime(2026, 12, 1, 8), granularity: DueGranularity.time),
        item('later', due: DateTime(2026, 12, 4)),
      ], now: now);
      CalendarMark markOf(DateTime day) => days[day]!.single.mark;
      expect(markOf(DateTime(2026, 11, 20)), CalendarMark.urgent);
      expect(markOf(DateTime(2026, 12, 1)), CalendarMark.urgent, reason: '20 hours away');
      expect(markOf(DateTime(2026, 12, 4)), CalendarMark.upcoming);
      expect(
        CalendarIndex.markFor(now.add(CalendarIndex.urgentWithin), now: now),
        CalendarMark.urgent,
        reason: 'exactly 24 hours counts',
      );
    });

    test('adds scheduled micro-steps as rings, and leaves ticked ones off', () {
      final goal = item(
        'goal',
        steps: [
          MicroStep(id: 's0', title: 'Open', scheduledSlot: DateTime(2026, 12, 3, 9).toUtc()),
          MicroStep(id: 's1', title: 'Outline'),
          MicroStep(
            id: 's2',
            title: 'Draft',
            scheduledSlot: DateTime(2026, 12, 3, 10).toUtc(),
            completed: true,
          ),
        ],
      );
      final day = CalendarIndex.byDay([goal], now: now)[DateTime(2026, 12, 3)]!;
      expect(day, hasLength(1));
      expect(day.single.mark, CalendarMark.microStep);
      expect(day.single.step!.id, 's0');
      expect(day.single.key, 'goal/s0');
      expect(day.single.hasTime, isTrue);
    });

    test('byImportance lists terracotta first, then stone, then rings', () {
      final goal = item(
        'goal',
        due: DateTime(2026, 12, 4),
        steps: [MicroStep(id: 's0', title: 'x', scheduledSlot: DateTime(2026, 12, 4, 8).toUtc())],
      );
      final urgent = item(
        'urgent',
        due: DateTime(2026, 12, 4, 1),
        granularity: DueGranularity.time,
      );
      final entries = CalendarIndex.byDay([goal, urgent], now: DateTime(2026, 12, 4, 0, 30));
      final ranked = CalendarIndex.byImportance(entries[DateTime(2026, 12, 4)]!);
      expect(ranked.map((e) => e.mark), [
        CalendarMark.urgent,
        CalendarMark.urgent,
        CalendarMark.microStep,
      ]);
    });
  });

  group('CalendarDays', () {
    test('a month grid is 42 days starting on the chosen weekday', () {
      final sunday = CalendarDays.monthGrid(DateTime(2026, 11), firstWeekday: DateTime.sunday);
      expect(sunday, hasLength(42));
      expect(sunday.first, DateTime(2026, 11));
      expect(sunday.first.weekday, DateTime.sunday);
      final monday = CalendarDays.monthGrid(DateTime(2026, 11), firstWeekday: DateTime.monday);
      expect(monday.first, DateTime(2026, 10, 26));
      expect(monday.last, DateTime(2026, 12, 6));
      expect(monday.map((d) => d.weekday).toSet(), {1, 2, 3, 4, 5, 6, 7});
    });

    test('every step is a calendar day, also across daylight-saving changes', () {
      for (final start in [DateTime(2026, 3, 6), DateTime(2026, 3, 27), DateTime(2026, 10, 30)]) {
        final grid = CalendarDays.monthGrid(start, firstWeekday: DateTime.monday);
        for (var i = 1; i < grid.length; i++) {
          expect(grid[i], CalendarDays.addDays(grid[i - 1], 1));
          expect(grid[i].hour, 0, reason: 'each cell starts at local midnight (${grid[i]})');
        }
      }
    });

    test('week and month stepping', () {
      final week = CalendarDays.weekOf(DateTime(2026, 11, 30), firstWeekday: DateTime.sunday);
      expect(week.first, DateTime(2026, 11, 29));
      expect(week.last, DateTime(2026, 12, 5));
      expect(CalendarDays.addMonths(DateTime(2026, 12), 1), DateTime(2027));
      expect(CalendarDays.addMonths(DateTime(2026, 1), -1), DateTime(2025, 12));
      expect(CalendarDays.monthOf(DateTime(2026, 11, 30, 9)), DateTime(2026, 11));
    });
  });
}
