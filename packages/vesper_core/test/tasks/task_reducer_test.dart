import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 05 task 1.1: the pure reducer. Dates are built as local calendar dates so the
/// assertions hold in any time zone.
void main() {
  final now = DateTime.utc(2026, 11, 30, 15);
  final localNoon = DateTime(2026, 11, 30, 12);

  ActionItem item({
    DateTime? due,
    DueGranularity? granularity,
    ActionStatus status = ActionStatus.open,
    List<MicroStep> steps = const [],
    List<String> applied = const [],
    DateTime? snoozedUntil,
    DateTime? completedAt,
  }) => ActionItem(
    id: 'a',
    sourceCardId: 'card',
    title: 'Phone Maya',
    dueDate: due?.toUtc(),
    dueGranularity: granularity,
    status: status,
    snoozedUntil: snoozedUntil,
    completedAt: completedAt,
    isGoal: steps.isNotEmpty,
    microSteps: steps,
    appliedCommandIds: applied,
    origin: ActionOrigin.scribe,
    createdAt: DateTime.utc(2026, 11, 1),
    updatedAt: DateTime.utc(2026, 11, 1),
  );

  group('state changes', () {
    test('Complete marks done with the time, and Reopen puts it back', () {
      final done = reduce(item(), const Complete(commandId: 'c1', itemId: 'a'), now);
      expect(done.status, ActionStatus.completed);
      expect(done.completedAt, now);
      expect(done.updatedAt, now);
      final back = reduce(done, const Reopen(commandId: 'c2', itemId: 'a'), now);
      expect(back.status, ActionStatus.open);
      expect(back.completedAt, isNull);
    });

    test('Dismiss hides the item and Reopen brings it back', () {
      final gone = reduce(item(), const Dismiss(commandId: 'c1', itemId: 'a'), now);
      expect(gone.status, ActionStatus.dismissed);
      expect(gone.isPending, isFalse);
      expect(
        reduce(gone, const Reopen(commandId: 'c2', itemId: 'a'), now).status,
        ActionStatus.open,
      );
    });

    test('Reschedule sets the date and reopens a snoozed item', () {
      final snoozed = item(
        status: ActionStatus.snoozed,
        due: DateTime.utc(2026, 12, 9),
        snoozedUntil: DateTime.utc(2026, 12, 9),
      );
      final picked = DateTime(2026, 12, 3, 18).toUtc();
      final next = reduce(
        snoozed,
        Reschedule(commandId: 'c1', itemId: 'a', to: picked, granularity: DueGranularity.time),
        now,
      );
      expect(next.status, ActionStatus.open);
      expect(next.dueDate, picked);
      expect(next.dueGranularity, DueGranularity.time);
      expect(next.snoozedUntil, isNull);
    });

    test('Reschedule to null clears the date', () {
      final next = reduce(
        item(due: DateTime.utc(2026, 12, 1), granularity: DueGranularity.day),
        const Reschedule(commandId: 'c1', itemId: 'a', to: null),
        now,
      );
      expect(next.dueDate, isNull);
      expect(next.dueGranularity, isNull);
    });

    test('a command for another item changes nothing', () {
      final it = item();
      expect(reduce(it, const Complete(commandId: 'c1', itemId: 'other'), now), it);
    });
  });

  group('idempotence', () {
    test('the same command id applies once', () {
      const complete = Complete(commandId: 'c1', itemId: 'a');
      final once = reduce(item(), complete, now);
      expect(once.appliedCommandIds, ['c1']);
      expect(reduce(once, complete, now.add(const Duration(hours: 3))), once);
    });

    test('a double tap of Snooze moves the date once', () {
      final due = DateTime(2026, 12, 3).toUtc();
      const snooze = Snooze(commandId: 'c1', itemId: 'a', by: Duration(days: 1));
      final once = reduce(item(due: due, granularity: DueGranularity.day), snooze, now);
      final twice = reduce(once, snooze, now);
      expect(twice.dueDate, once.dueDate);
      expect(once.dueDate!.toLocal(), DateTime(2026, 12, 4));
    });

    test('a command that does not apply changes nothing but is remembered', () {
      final dismissed = item(status: ActionStatus.dismissed);
      const snooze = Snooze(commandId: 'c1', itemId: 'a', by: Duration(days: 1));
      final after = reduce(dismissed, snooze, now);
      expect(after.status, ActionStatus.dismissed);
      expect(after.dueDate, isNull);
      expect(after.updatedAt, dismissed.updatedAt);
      expect(after.appliedCommandIds, ['c1']);
      expect(changesActionState(dismissed, after), isFalse);
      // Once the item is open again, the same old command still does nothing.
      final reopened = reduce(after, const Reopen(commandId: 'c2', itemId: 'a'), now);
      expect(reduce(reopened, snooze, now).dueDate, isNull);
    });

    test('only the newest 64 command ids are remembered', () {
      var it = item();
      for (var i = 0; i < 70; i++) {
        it = reduce(it, Complete(commandId: 'c$i', itemId: 'a'), now);
      }
      expect(it.appliedCommandIds, hasLength(appliedCommandLimit));
      expect(it.appliedCommandIds.first, 'c6');
      expect(it.appliedCommandIds.last, 'c69');
    });
  });

  group('snooze', () {
    test('counts from the due date when it is still ahead', () {
      final due = DateTime(2026, 12, 3, 20).toUtc();
      final next = reduce(
        item(due: due, granularity: DueGranularity.time),
        const Snooze(commandId: 'c1', itemId: 'a', by: Duration(days: 7)),
        now,
      );
      expect(next.dueDate!.toLocal(), DateTime(2026, 12, 10, 20));
      expect(next.status, ActionStatus.snoozed);
      expect(next.snoozedUntil, next.dueDate);
    });

    test('counts from now when the item is overdue or has no date', () {
      final overdue = reduce(
        item(due: DateTime(2026, 11, 20).toUtc(), granularity: DueGranularity.day),
        Snooze(commandId: 'c1', itemId: 'a', by: const Duration(days: 1)),
        localNoon,
      );
      expect(overdue.dueDate!.toLocal(), DateTime(2026, 12, 1));
      final undated = reduce(
        item(),
        const Snooze(commandId: 'c1', itemId: 'a', by: Duration(days: 7)),
        localNoon,
      );
      expect(undated.dueDate!.toLocal(), DateTime(2026, 12, 7));
      expect(undated.dueGranularity, DueGranularity.day);
    });

    test('an amount that is not whole days is added as exact time', () {
      final next = reduce(
        item(),
        const Snooze(commandId: 'c1', itemId: 'a', by: Duration(hours: 3, minutes: 30)),
        now,
      );
      expect(next.dueDate, now.add(const Duration(hours: 3, minutes: 30)));
      expect(next.dueGranularity, DueGranularity.time);
    });

    test('a snooze of zero or less, or of a done item, changes nothing', () {
      for (final by in [Duration.zero, const Duration(minutes: -5)]) {
        final next = reduce(item(), Snooze(commandId: 'c1', itemId: 'a', by: by), now);
        expect(next.status, ActionStatus.open);
        expect(next.dueDate, isNull);
      }
      final done = item(status: ActionStatus.completed, completedAt: now);
      expect(
        reduce(done, const Snooze(commandId: 'c1', itemId: 'a', by: Duration(days: 1)), now).status,
        ActionStatus.completed,
      );
    });

    test('reads as snoozed until the new due time, then as open again', () {
      final next = reduce(
        item(),
        const Snooze(commandId: 'c1', itemId: 'a', by: Duration(hours: 2)),
        now,
      );
      final due = next.dueDate!;
      expect(next.statusAt(now), ActionStatus.snoozed);
      expect(next.statusAt(due.subtract(const Duration(microseconds: 1))), ActionStatus.snoozed);
      expect(next.statusAt(due), ActionStatus.open);
      expect(next.statusAt(due.add(const Duration(days: 3))), ActionStatus.open);
      expect(next.isPending, isTrue, reason: 'a snoozed item is still a task');
    });
  });

  group('micro-steps', () {
    final steps = [
      const MicroStep(id: 's0', title: 'Open the notes'),
      MicroStep(id: 's1', title: 'Outline it', scheduledSlot: DateTime.utc(2026, 12, 2, 15)),
    ];

    test('schedule, complete and uncomplete change that step only', () {
      final goal = item(steps: steps);
      final slot = DateTime.utc(2026, 12, 3, 14, 30);
      final scheduled = reduce(
        goal,
        ScheduleMicroStep(commandId: 'c1', itemId: 'a', stepId: 's0', slot: slot),
        now,
      );
      expect(scheduled.microSteps[0].scheduledSlot, slot);
      expect(scheduled.microSteps[1], steps[1]);
      final done = reduce(
        scheduled,
        const CompleteMicroStep(commandId: 'c2', itemId: 'a', stepId: 's0'),
        now,
      );
      expect(done.microSteps[0].completed, isTrue);
      final undone = reduce(
        done,
        const UncompleteMicroStep(commandId: 'c3', itemId: 'a', stepId: 's0'),
        now,
      );
      expect(undone.microSteps[0].completed, isFalse);
      final cleared = reduce(
        undone,
        const ScheduleMicroStep(commandId: 'c4', itemId: 'a', stepId: 's1', slot: null),
        now,
      );
      expect(cleared.microSteps[1].scheduledSlot, isNull);
    });

    test('an unknown step changes nothing', () {
      final goal = item(steps: steps);
      final next = reduce(
        goal,
        const CompleteMicroStep(commandId: 'c1', itemId: 'a', stepId: 'nope'),
        now,
      );
      expect(next.microSteps, steps);
      expect(changesActionState(goal, next), isFalse);
    });
  });

  group('undo is a compensating command', () {
    ActionItem run(ActionItem start, ActionCommand cmd) {
      final changed = reduce(start, cmd, now);
      final undo = ActionUndo.compensate(start, cmd, commandId: 'u${cmd.commandId}')!;
      return reduce(changed, undo, now);
    }

    test('Complete and Dismiss are undone by Reopen', () {
      final start = item(due: DateTime.utc(2026, 12, 1), granularity: DueGranularity.day);
      for (final cmd in <ActionCommand>[
        const Complete(commandId: 'c1', itemId: 'a'),
        const Dismiss(commandId: 'c1', itemId: 'a'),
      ]) {
        final back = run(start, cmd);
        expect(back.status, ActionStatus.open);
        expect(back.dueDate, start.dueDate);
        expect(back.completedAt, isNull);
      }
    });

    test('Snooze is undone by a Reschedule to the earlier date, or to none', () {
      final dated = item(due: DateTime(2026, 12, 3).toUtc(), granularity: DueGranularity.day);
      const snooze = Snooze(commandId: 'c1', itemId: 'a', by: Duration(days: 7));
      final back = run(dated, snooze);
      expect(back.dueDate, dated.dueDate);
      expect(back.dueGranularity, DueGranularity.day);
      expect(back.status, ActionStatus.open);
      final undated = run(item(), snooze);
      expect(undated.dueDate, isNull);
      expect(undated.dueGranularity, isNull);
    });

    test('micro-step commands are undone by their opposite', () {
      final goal = item(
        steps: const [MicroStep(id: 's0', title: 'Open the notes')],
      );
      final back = run(goal, const CompleteMicroStep(commandId: 'c1', itemId: 'a', stepId: 's0'));
      expect(back.microSteps.single.completed, isFalse);
      final slot = DateTime.utc(2026, 12, 3, 14);
      final unscheduled = run(
        goal,
        ScheduleMicroStep(commandId: 'c2', itemId: 'a', stepId: 's0', slot: slot),
      );
      expect(unscheduled.microSteps.single.scheduledSlot, isNull);
    });

    test('there is nothing to compensate for a step that does not exist', () {
      expect(
        ActionUndo.compensate(
          item(),
          const ScheduleMicroStep(commandId: 'c1', itemId: 'a', stepId: 'x', slot: null),
          commandId: 'u',
        ),
        isNull,
      );
    });
  });

  group('command values', () {
    test('commands are equal by type, ids and details', () {
      expect(
        const Snooze(commandId: 'c', itemId: 'a', by: Duration(days: 1)),
        const Snooze(commandId: 'c', itemId: 'a', by: Duration(days: 1)),
      );
      expect(
        const Snooze(commandId: 'c', itemId: 'a', by: Duration(days: 1)),
        isNot(const Snooze(commandId: 'c', itemId: 'a', by: Duration(days: 7))),
      );
      expect(
        const Complete(commandId: 'c', itemId: 'a'),
        isNot(const Dismiss(commandId: 'c', itemId: 'a')),
      );
    });
  });
}
