import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 05 task 3: the slot finder's documented cases and the offline template. Local time
/// is used throughout, whatever zone the machine is in.
void main() {
  DateTime at(int d, int h, [int m = 0]) => DateTime(2026, 12, d, h, m);
  TimeInterval busy(DateTime start, int minutes) =>
      TimeInterval(start, start.add(Duration(minutes: minutes)));

  group('ceilToHalfHour', () {
    test('rounds up to :00 or :30 and keeps a time already on one', () {
      expect(SlotFinder.ceilToHalfHour(at(1, 8, 51)), at(1, 9));
      expect(SlotFinder.ceilToHalfHour(at(1, 9, 1)), at(1, 9, 30));
      expect(SlotFinder.ceilToHalfHour(at(1, 9, 30)), at(1, 9, 30));
      expect(SlotFinder.ceilToHalfHour(at(1, 9, 31)), at(1, 10));
      expect(SlotFinder.ceilToHalfHour(DateTime(2026, 12, 1, 9, 30, 0, 1)), at(1, 10));
      expect(SlotFinder.ceilToHalfHour(at(1, 23, 45)), at(2, 0));
    });
  });

  group('placeSteps', () {
    test('one a day starts at the next half hour and moves to the next day', () {
      final slots = SlotFinder.placeSteps(count: 3, from: at(1, 8, 51), busy: const []);
      expect([for (final s in slots) s.start], [at(1, 9), at(2, 9), at(3, 9)]);
      expect(slots.first.end, at(1, 9, 10));
    });

    test('all today follows the half hours one after another', () {
      final slots = SlotFinder.placeSteps(
        count: 4,
        from: at(1, 14, 5),
        busy: const [],
        spread: Spread.allToday,
      );
      expect(
        [for (final s in slots) s.start],
        [at(1, 14, 30), at(1, 15), at(1, 15, 30), at(1, 16)],
      );
    });

    test('a start before opening waits for 09:00, one after closing goes to tomorrow', () {
      expect(
        SlotFinder.placeSteps(count: 1, from: at(1, 6), busy: const []).single.start,
        at(1, 9),
      );
      expect(
        SlotFinder.placeSteps(count: 1, from: at(1, 20, 45), busy: const []).single.start,
        at(2, 9),
        reason: '21:00 would end after closing',
      );
      expect(
        SlotFinder.placeSteps(count: 1, from: at(1, 20, 20), busy: const []).single.start,
        at(1, 20, 30),
        reason: '20:30 to 20:40 still fits',
      );
    });

    test('skips busy time, touching it is allowed', () {
      final slots = SlotFinder.placeSteps(
        count: 3,
        from: at(1, 9),
        busy: [busy(at(1, 9), 30), busy(at(1, 10, 5), 10)],
        spread: Spread.allToday,
      );
      // 09:00 is busy (to 09:30). 09:30 only touches the end of that, so it is free. 10:00
      // runs to 10:10, over the busy 10:05, so it is skipped. 10:30 and 11:00 are free.
      expect([for (final s in slots) s.start], [at(1, 9, 30), at(1, 10, 30), at(1, 11)]);
    });

    test('a fully booked fortnight gives nothing, a partly booked one gives fewer', () {
      final everything = busy(at(1, 0), 20 * 24 * 60);
      expect(SlotFinder.placeSteps(count: 3, from: at(1, 9), busy: [everything]), isEmpty);
      final allButTwoDays = [busy(at(1, 0), 12 * 24 * 60)];
      final slots = SlotFinder.placeSteps(count: 5, from: at(1, 9), busy: allButTwoDays);
      expect(slots.length, 2, reason: 'days 13 and 14 of the horizon are free');
      expect(slots.first.start, at(13, 9));
    });

    test('gives up after 14 days', () {
      final slots = SlotFinder.placeSteps(count: 20, from: at(1, 9), busy: const []);
      expect(slots.length, 14);
      expect(slots.last.start, at(14, 9));
    });

    test('a count of zero or less places nothing', () {
      expect(SlotFinder.placeSteps(count: 0, from: at(1, 9), busy: const []), isEmpty);
      expect(SlotFinder.placeSteps(count: -2, from: at(1, 9), busy: const []), isEmpty);
    });

    test('custom working hours are honored', () {
      final slots = SlotFinder.placeSteps(
        count: 3,
        from: at(1, 6),
        busy: const [],
        hours: const WorkingHours(startHour: 18, endHour: 19),
        spread: Spread.allToday,
      );
      expect([for (final s in slots) s.start], [at(1, 18), at(1, 18, 30), at(2, 18)]);
    });
  });

  group('busyFor', () {
    ActionItem item(
      String id, {
      DateTime? due,
      DueGranularity? g,
      List<MicroStep> steps = const [],
      ActionStatus status = ActionStatus.open,
    }) => ActionItem(
      id: id,
      sourceCardId: 'c',
      title: id,
      dueDate: due?.toUtc(),
      dueGranularity: g,
      status: status,
      microSteps: steps,
      origin: ActionOrigin.chronomancer,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );

    test('holds timed deadlines and scheduled steps, not all-day deadlines or done work', () {
      final items = [
        item('timed', due: at(2, 18), g: DueGranularity.time),
        item('allday', due: at(2, 9), g: DueGranularity.day),
        item(
          'goal',
          steps: [
            MicroStep(id: 's0', title: 'a', scheduledSlot: at(3, 9).toUtc()),
            MicroStep(id: 's1', title: 'b', scheduledSlot: at(4, 9).toUtc(), completed: true),
            const MicroStep(id: 's2', title: 'c'),
          ],
        ),
        item('done', due: at(5, 9), g: DueGranularity.time, status: ActionStatus.completed),
      ];
      final result = SlotFinder.busyFor(items);
      expect(result.length, 2);
      expect(
        result.any((i) => i.start == at(2, 18).toUtc() && i.end == at(2, 18, 30).toUtc()),
        isTrue,
      );
      expect(
        result.any((i) => i.start == at(3, 9).toUtc() && i.end == at(3, 9, 10).toUtc()),
        isTrue,
      );
    });

    test('leaves out the goal being placed so it can be placed again', () {
      final goal = item(
        'goal',
        steps: [MicroStep(id: 's0', title: 'a', scheduledSlot: at(3, 9).toUtc())],
      );
      expect(SlotFinder.busyFor([goal], exceptItemId: 'goal'), isEmpty);
    });
  });

  group('LocalMicroSteps', () {
    test('makes four verb-first steps from the goal keywords', () {
      final steps = LocalMicroSteps.forGoal('Learn Spanish');
      expect(steps.length, 4);
      expect(steps.first, 'Open your notes and materials for Spanish');
      expect(steps[1], 'Outline the main parts of Spanish');
      expect(steps[2], 'Do the first small piece of Spanish');
      expect(steps[3], startsWith('Review '));
      for (final s in steps) {
        expect(s, matches(RegExp(r'^[A-Z][a-z]+ ')), reason: 'starts with a verb');
        expect(s.length, lessThanOrEqualTo(LocalMicroSteps.maxTitleLength));
      }
    });

    test('keeps the whole goal when it has no leading verb, and handles odd input', () {
      expect(LocalMicroSteps.keywords('thesis proposal.'), 'thesis proposal');
      expect(LocalMicroSteps.keywords('Write the thesis proposal!'), 'the thesis proposal');
      expect(LocalMicroSteps.keywords('Learn'), 'Learn', reason: 'a lone verb is the subject');
      expect(LocalMicroSteps.keywords('   '), 'this goal');
      expect(LocalMicroSteps.keywords(''), 'this goal');
      final long = 'Plan ${'the great migration of everything ' * 8}';
      expect(
        LocalMicroSteps.keywords(long).length,
        lessThanOrEqualTo(LocalMicroSteps.maxKeywordLength),
      );
      for (final s in LocalMicroSteps.forGoal(long)) {
        expect(s.length, lessThanOrEqualTo(LocalMicroSteps.maxTitleLength));
      }
    });
  });
}
