@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:kiri_check/stateful_test.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/arbitraries.dart';
import '../support/in_memory_action_store.dart';
import '../support/pbt.dart';

/// PBT P5, stateful (spec 05 task 1.2, Requirements 1.2 to 1.6).
///
/// Two command generators, the **card chip** and the **Grimoire**, issue commands for a
/// shared set of items, interleaved at random with clock jumps (forwards and backwards). Each
/// command goes through the in-memory bus and store, which keep items as JSON rows like the
/// database. The model applies the same ordered commands to the same starting items with one
/// `fold(reduce)`. After every command:
///
/// - the stored items equal the model's, whoever issued each command;
/// - re-applying the command, or any earlier one, changes nothing (idempotence);
/// - a snooze strictly increases the due date, and the item reads open again exactly at it;
/// - the source card's `lastInteractedAt` is the time of the last command that changed state;
/// - the card chip's reading of an item and the Grimoire's (to-do group, calendar day) agree.
void main() {
  configurePbt();

  property('property P5: card and Grimoire commands converge with a single fold of reduce', () {
    // KIRI_RUNS (100 locally, 300 in CI) is the number of command sequences.
    runBehavior(_SyncBehavior(), maxCycles: KiriCheck.maxExamples, maxSteps: 40);
  });

  property('property: a snooze strictly increases the due date and wakes at it', () {
    forAll(
      combine4(
        nullable(instantArb()),
        instantArb(),
        integer(min: 1, max: 60 * 24 * 400),
        combine2(boolean(), nullable(boolean())),
      ),
      (p) {
        final (due, now, minutes, (wholeDays, timed)) = p;
        final by = wholeDays ? Duration(days: 1 + minutes % 30) : Duration(minutes: minutes);
        final item = _item(
          'a',
          dueDate: due,
          granularity: due == null
              ? null
              : (timed ?? false)
              ? DueGranularity.time
              : DueGranularity.day,
        );
        final next = reduce(item, Snooze(commandId: 's', itemId: 'a', by: by), now);
        expect(next.status, ActionStatus.snoozed);
        expect(next.dueDate!.isAfter(now), isTrue, reason: 'later than now');
        if (due != null) {
          expect(next.dueDate!.isAfter(due), isTrue, reason: 'later than the old due date');
        }
        expect(next.snoozedUntil, next.dueDate);
        expect(next.statusAt(next.dueDate!), ActionStatus.open, reason: 'reads open when due');
        expect(
          next.statusAt(next.dueDate!.subtract(const Duration(microseconds: 1))),
          ActionStatus.snoozed,
        );
      },
    );
  });

  property('property: any command id applies once, whatever the item and the clock', () {
    forAll(combine3(instantArb(), integer(min: 0, max: 7), integer(min: 0, max: 2000)), (p) {
      final (now, kind, n) = p;
      final item = _goal('a');
      final command = _commandOf(kind, 'a', 'c1', n, now);
      final once = reduce(item, command, now);
      final twice = reduce(once, command, now.add(Duration(minutes: n)));
      expect(twice, once);
    });
  });
}

// ------------------------------------------------------------------------ items

ActionItem _item(
  String id, {
  String card = 'card_a',
  DateTime? dueDate,
  DueGranularity? granularity,
  bool isGoal = false,
  List<MicroStep> steps = const [],
  ActionStatus status = ActionStatus.open,
}) {
  final t = DateTime.utc(2026, 11, 20, 9);
  return ActionItem(
    id: id,
    sourceCardId: card,
    title: 'Item $id',
    dueDate: dueDate,
    dueGranularity: granularity,
    status: status,
    isGoal: isGoal,
    microSteps: steps,
    origin: ActionOrigin.chronomancer,
    createdAt: t,
    updatedAt: t,
  );
}

ActionItem _goal(String id) => _item(
  id,
  card: 'card_b',
  isGoal: true,
  steps: [
    const MicroStep(id: 'g_s0', title: 'Open the notes'),
    MicroStep(id: 'g_s1', title: 'Outline it', scheduledSlot: DateTime.utc(2026, 12, 2, 15)),
    const MicroStep(id: 'g_s2', title: 'Write one page', completed: true),
  ],
);

const _stepIds = ['g_s0', 'g_s1', 'g_s2'];

ActionCommand _commandOf(int kind, String item, String id, int n, DateTime at) => switch (kind) {
  0 => Complete(commandId: id, itemId: item),
  1 => Dismiss(commandId: id, itemId: item),
  2 => Reopen(commandId: id, itemId: item),
  3 => Snooze(
    commandId: id,
    itemId: item,
    by: Duration(minutes: n),
  ),
  4 => Reschedule(commandId: id, itemId: item, to: at, granularity: DueGranularity.time),
  5 => ScheduleMicroStep(commandId: id, itemId: item, stepId: _stepIds[n % 3], slot: at),
  6 => CompleteMicroStep(commandId: id, itemId: item, stepId: _stepIds[n % 3]),
  _ => UncompleteMicroStep(commandId: id, itemId: item, stepId: _stepIds[n % 3]),
};

// ------------------------------------------------------------------------ specs

/// What a surface asked for. The same spec is turned into the same command for the model
/// and for the system.
enum _Kind {
  complete,
  dismiss,
  reopen,
  snoozeDay,
  snoozeWeek,
  snoozeFor,
  reschedule,
  clearDate,
  scheduleStep,
  unscheduleStep,
  completeStep,
  uncompleteStep,
  undo,
  redeliver,
}

typedef _Spec = ({_Kind kind, String item, int n, DateTime at, bool flag});

/// The card chip and drawer offer the one-tap overrides, `Undo`, and nothing about steps.
const _cardKinds = [
  _Kind.complete,
  _Kind.dismiss,
  _Kind.snoozeDay,
  _Kind.snoozeWeek,
  _Kind.reschedule,
  _Kind.undo,
  _Kind.redeliver,
];

/// The Grimoire offers the same, plus reopening from "Done today", any snooze length,
/// clearing a date and the micro-step commands.
const _grimoireKinds = [
  _Kind.complete,
  _Kind.dismiss,
  _Kind.reopen,
  _Kind.snoozeDay,
  _Kind.snoozeWeek,
  _Kind.snoozeFor,
  _Kind.reschedule,
  _Kind.clearDate,
  _Kind.scheduleStep,
  _Kind.unscheduleStep,
  _Kind.completeStep,
  _Kind.uncompleteStep,
  _Kind.undo,
  _Kind.redeliver,
];

Arbitrary<_Spec> _specArb(List<_Kind> kinds, List<String> items) => combine4(
  constantFrom(kinds),
  constantFrom(items),
  integer(min: 0, max: 20000),
  combine2(instantArb(), boolean()),
).map((p) => (kind: p.$1, item: p.$2, n: p.$3, at: p.$4.$1, flag: p.$4.$2));

/// What both sides know, so a spec becomes the same command on each.
abstract interface class _Side {
  List<ActionCommand> get log;
  Map<String, (ActionItem, ActionCommand)> get lastIssued;
}

/// The command for [spec] with id [id], or null when there is nothing to do.
ActionCommand? _build(_Spec spec, String id, _Side side) {
  final item = spec.item;
  switch (spec.kind) {
    case _Kind.complete:
      return Complete(commandId: id, itemId: item);
    case _Kind.dismiss:
      return Dismiss(commandId: id, itemId: item);
    case _Kind.reopen:
      return Reopen(commandId: id, itemId: item);
    case _Kind.snoozeDay:
      return Snooze(commandId: id, itemId: item, by: const Duration(days: 1));
    case _Kind.snoozeWeek:
      return Snooze(commandId: id, itemId: item, by: const Duration(days: 7));
    case _Kind.snoozeFor:
      // Zero is a valid draw: a snooze of nothing must change nothing.
      return Snooze(
        commandId: id,
        itemId: item,
        by: Duration(minutes: spec.n),
      );
    case _Kind.reschedule:
      return Reschedule(
        commandId: id,
        itemId: item,
        to: spec.at,
        granularity: spec.flag ? DueGranularity.time : DueGranularity.day,
      );
    case _Kind.clearDate:
      return Reschedule(commandId: id, itemId: item, to: null);
    case _Kind.scheduleStep:
      return ScheduleMicroStep(
        commandId: id,
        itemId: item,
        stepId: _stepIds[spec.n % 3],
        slot: spec.at,
      );
    case _Kind.unscheduleStep:
      return ScheduleMicroStep(
        commandId: id,
        itemId: item,
        stepId: _stepIds[spec.n % 3],
        slot: null,
      );
    case _Kind.completeStep:
      return CompleteMicroStep(commandId: id, itemId: item, stepId: _stepIds[spec.n % 3]);
    case _Kind.uncompleteStep:
      return UncompleteMicroStep(commandId: id, itemId: item, stepId: _stepIds[spec.n % 3]);
    case _Kind.undo:
      final last = side.lastIssued[item];
      return last == null ? null : ActionUndo.compensate(last.$1, last.$2, commandId: id);
    case _Kind.redeliver:
      return side.log.isEmpty ? null : side.log[spec.n % side.log.length];
  }
}

bool _possible(_Side side, _Spec spec) => switch (spec.kind) {
  _Kind.undo => side.lastIssued.containsKey(spec.item),
  _Kind.redeliver => side.log.isNotEmpty,
  _ => true,
};

// ------------------------------------------------------------------------ model

/// The single reducer's view: the items, folded.
final class _Model implements _Side {
  _Model(this.now, this.items);

  DateTime now;
  int serial = 0;
  final Map<String, ActionItem> items;
  @override
  final List<ActionCommand> log = [];
  @override
  final Map<String, (ActionItem, ActionCommand)> lastIssued = {};
  final Map<String, DateTime> touched = {};

  void issue(_Spec spec) {
    final id = 'c${serial++}';
    final command = _build(spec, id, this);
    if (command == null) return;
    final before = items[command.itemId]!;
    final after = reduce(before, command, now);
    items[command.itemId] = after;
    if (spec.kind != _Kind.redeliver) {
      log.add(command);
      lastIssued[command.itemId] = (before, command);
    }
    if (changesActionState(before, after)) touched[before.sourceCardId] = now.toUtc();
  }
}

// ----------------------------------------------------------------------- system

/// The real bus and store, with the two surfaces' readings of them.
final class _System implements _Side {
  _System(this.model) : now = model.now;

  /// The same object the framework updates, so at the start of every command it describes
  /// the state the previous commands left behind.
  final _Model model;
  DateTime now;
  int serial = 0;
  final InMemoryActionStore store = InMemoryActionStore();
  @override
  final List<ActionCommand> log = [];
  @override
  final Map<String, (ActionItem, ActionCommand)> lastIssued = {};

  void issue(_Spec spec) {
    audit();
    final id = 'c${serial++}';
    final command = _build(spec, id, this);
    if (command == null) return;
    final applied = store.dispatch(command, now)!;
    final (:before, :after, :touchedCard) = applied;
    if (spec.kind != _Kind.redeliver) {
      log.add(command);
      lastIssued[command.itemId] = (before, command);
    }

    // Idempotence: delivering the very same command again changes nothing at all.
    final again = store.dispatch(command, now)!;
    expect(again.after, after, reason: 'a second delivery of $command is a no-op');
    expect(again.touchedCard, isFalse, reason: 'and does not touch the card');
    if (spec.kind == _Kind.redeliver) {
      expect(after, before, reason: 'an earlier command, delivered again, changes nothing');
    }
    expect(
      touchedCard,
      changesActionState(before, after),
      reason: 'the card is touched exactly when the state changes',
    );

    // A snooze strictly increases the due date.
    // (A redelivered snooze is the idempotence case above: it moves nothing.)
    final fresh = spec.kind != _Kind.redeliver;
    if (fresh && command is Snooze && before.isPending && command.by > Duration.zero) {
      expect(after.status, ActionStatus.snoozed);
      expect(after.dueDate!.isAfter(now), isTrue);
      if (before.dueDate != null) {
        expect(after.dueDate!.isAfter(before.dueDate!), isTrue, reason: 'snooze moves it later');
      }
      expect(after.statusAt(after.dueDate!), ActionStatus.open);
    }
    if (command is Snooze && (!fresh || !before.isPending || command.by <= Duration.zero)) {
      expect(after.dueDate, before.dueDate, reason: 'a snooze that does not apply moves nothing');
    }
  }

  /// Compares everything the model knows with the store and with both surfaces. Runs at the
  /// start of each command and in the explicit audit command, so every state is checked.
  void audit() {
    final m = model;
    final stored = store.readAll();
    expect(stored.map((i) => i.id).toList(), (m.items.keys.toList()..sort()));
    for (final item in stored) {
      expect(item, m.items[item.id], reason: '${item.id} equals the single fold of reduce');
      expect(
        item.appliedCommandIds.length <= appliedCommandLimit,
        isTrue,
        reason: 'the applied ids stay bounded',
      );
    }
    expect(store.lastInteractedAt, m.touched, reason: 'lastInteractedAt of each source card');
    expect(now, m.now, reason: 'the store and the model agree on the time');
    _surfacesAgree(stored);
  }

  /// "I never see a task done on the card but open in the calendar": the card chip's reading
  /// of each item and the Grimoire's (to-do group, calendar day) must be the same story.
  void _surfacesAgree(List<ActionItem> items) {
    final groups = TodoGroups.of(items, now: now);
    final days = CalendarIndex.byDay(items, now: now);
    final today = CalendarDays.dayOf(now);
    for (final item in items) {
      final chipOpen = item.isPending;
      final inStream = [...groups.today, ...groups.upcoming, ...groups.someday].contains(item);
      expect(inStream, chipOpen, reason: '${item.id}: to-do stream vs card chip');
      final onCalendar = [
        for (final entry in days.values.expand((e) => e))
          if (entry.item.id == item.id && !entry.isStep) entry,
      ];
      expect(
        onCalendar.isNotEmpty,
        chipOpen && item.dueDate != null,
        reason: '${item.id}: calendar',
      );
      if (onCalendar.isNotEmpty) {
        expect(days[CalendarDays.dayOf(item.dueDate!)], contains(onCalendar.single));
      }
      final doneToday =
          item.status == ActionStatus.completed &&
          item.completedAt != null &&
          CalendarDays.sameDay(CalendarDays.dayOf(item.completedAt!), today);
      expect(groups.doneToday.contains(item), doneToday, reason: '${item.id}: done today');
      if (item.status == ActionStatus.dismissed) {
        expect(
          [...groups.today, ...groups.upcoming, ...groups.someday, ...groups.doneToday],
          isNot(contains(item)),
          reason: 'a dismissed item is hidden everywhere',
        );
      }
    }
  }
}

final class _SyncBehavior extends Behavior<_Model, _System> {
  static final _start = DateTime.utc(2026, 11, 30, 12);

  static List<ActionItem> _initial() => [
    _item('a_dated', dueDate: DateTime.utc(2026, 12, 2), granularity: DueGranularity.day),
    _item('a_undated'),
    _goal('a_goal'),
  ];

  @override
  _Model initialState() => _Model(_start, {for (final i in _initial()) i.id: i});

  @override
  _System createSystem(_Model s) {
    final system = _System(s);
    _initial().forEach(system.store.insert);
    return system;
  }

  @override
  void destroySystem(_System system) {}

  @override
  List<Command<_Model, _System>> generateCommands(_Model s) {
    final ids = s.items.keys.toList()..sort();
    final card = _specArb(_cardKinds, ids);
    final grimoire = _specArb(_grimoireKinds, ids);

    Action1<_Model, _System, _Spec, void> issuer(String name, Arbitrary<_Spec> arb) =>
        Action1<_Model, _System, _Spec, void>(
          name,
          arb,
          precondition: _possible,
          nextState: (m, spec) => m.issue(spec),
          run: (sys, spec) => sys.issue(spec),
        );

    return [
      issuer('card chip sends a command', card),
      issuer('Grimoire sends a command', grimoire),
      Action1<_Model, _System, int, void>(
        'move the clock, two days back to ten days forward',
        integer(min: -2 * 24 * 60, max: 10 * 24 * 60),
        nextState: (m, minutes) => m.now = m.now.add(Duration(minutes: minutes)),
        run: (sys, minutes) {
          sys.audit();
          sys.now = sys.now.add(Duration(minutes: minutes));
        },
      ),
      Action0<_Model, _System, void>(
        'audit both surfaces against the single fold',
        nextState: (m) {},
        run: (sys) => sys.audit(),
      ),
    ];
  }
}
