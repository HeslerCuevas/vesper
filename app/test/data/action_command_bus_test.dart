import 'dart:math';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/actions/action_command_bus.dart';
import 'package:vesper/data/actions/action_item_repository.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 05 task 1.3: the command bus and the action item repository on a real database.
/// One transaction per command; the source card's `lastInteractedAt` moves with every state
/// change; and the stored result always equals a single fold of the pure reducer (P5, on
/// SQLite).
void main() {
  final created = DateTime.utc(2026, 11, 1, 9);
  final t0 = DateTime.utc(2026, 11, 30, 12);

  late VesperDatabase db;
  late ActionItemRepository repo;
  late ActionCommandBus bus;

  Future<void> insertItem(
    String id, {
    String card = 'card_a',
    DateTime? due,
    bool goal = false,
  }) async {
    await db
        .into(db.actionItems)
        .insert(
          ActionItemsCompanion.insert(
            id: id,
            sourceCardId: card,
            title: 'Item $id',
            status: 'open',
            origin: 'scribe',
            appliedCommandIds: const [],
            dueDate: Value(due),
            dueGranularity: Value(due == null ? null : 'day'),
            isGoal: Value(goal),
            createdAt: created,
            updatedAt: created,
          ),
        );
    if (goal) {
      for (var i = 0; i < 3; i++) {
        await db
            .into(db.microSteps)
            .insert(
              MicroStepsCompanion.insert(
                id: '${id}_s$i',
                actionItemId: id,
                ord: i,
                title: 'Step $i',
              ),
            );
      }
    }
  }

  Future<DateTime> touched(String cardId) async =>
      (await (db.select(db.cards)..where((c) => c.id.equals(cardId))).getSingle()).lastInteractedAt;

  setUp(() async {
    db = memoryDatabase();
    repo = ActionItemRepository(db);
    bus = ActionCommandBus(repo);
    final cards = CardRepository(db, MediaStore(db));
    await storeAll(cards, [
      makeCard('card_a', createdAt: created, headline: 'A'),
      makeCard('card_b', createdAt: created, headline: 'B'),
    ]);
  });
  tearDown(() => db.close());

  test('schema v3 already holds what the reducer needs, so there is no migration', () async {
    final cols = await db.customSelect("SELECT name FROM pragma_table_info('action_items')").get();
    final names = {for (final r in cols) r.read<String>('name')};
    expect(
      names,
      containsAll(['applied_command_ids', 'snoozed_until', 'is_goal', 'completed_at', 'due_date']),
    );
    final steps = await db.customSelect("SELECT name FROM pragma_table_info('micro_steps')").get();
    expect({
      for (final r in steps) r.read<String>('name'),
    }, containsAll(['slot_start', 'completed']));
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type='table'").get();
    expect({for (final r in tables) r.read<String>('name')}, contains('notifications'));
  });

  test('Complete is stored, remembered and touches the source card, all together', () async {
    await insertItem('a1');
    await withClock(Clock.fixed(t0), () async {
      final result = await bus.dispatch(const Complete(commandId: 'c1', itemId: 'a1'));
      expect(result!.touchedCard, isTrue);
    });
    final item = (await repo.byId('a1'))!;
    expect(item.status, ActionStatus.completed);
    expect(item.completedAt, t0);
    expect(item.appliedCommandIds, ['c1']);
    expect(await touched('card_a'), t0);
    expect(await touched('card_b'), created, reason: 'another card is left alone');
  });

  test('a command delivered twice writes and touches once', () async {
    await insertItem('a1');
    await withClock(
      Clock.fixed(t0),
      () => bus.dispatch(const Complete(commandId: 'c1', itemId: 'a1')),
    );
    final again = await withClock(
      Clock.fixed(t0.add(const Duration(hours: 1))),
      () => bus.dispatch(const Complete(commandId: 'c1', itemId: 'a1')),
    );
    expect(again!.wrote, isFalse);
    expect(again.touchedCard, isFalse);
    expect(await touched('card_a'), t0);
  });

  test('a command that does not apply is remembered but does not touch the card', () async {
    await insertItem('a1');
    await withClock(
      Clock.fixed(t0),
      () => bus.dispatch(const Dismiss(commandId: 'c1', itemId: 'a1')),
    );
    final later = t0.add(const Duration(days: 1));
    final result = await withClock(
      Clock.fixed(later),
      () => bus.dispatch(const Snooze(commandId: 'c2', itemId: 'a1', by: Duration(days: 1))),
    );
    expect(result!.touchedCard, isFalse);
    expect(result.wrote, isTrue);
    final item = (await repo.byId('a1'))!;
    expect(item.status, ActionStatus.dismissed);
    expect(item.appliedCommandIds, ['c1', 'c2']);
    expect(await touched('card_a'), t0);
  });

  test('Snooze stores the snoozed state and the later date', () async {
    final due = DateTime(2026, 12, 3).toUtc();
    await insertItem('a1', due: due);
    await withClock(
      Clock.fixed(t0),
      () => bus.dispatch(const Snooze(commandId: 'c1', itemId: 'a1', by: Duration(days: 7))),
    );
    final item = (await repo.byId('a1'))!;
    expect(item.status, ActionStatus.snoozed);
    expect(item.dueDate!.toLocal(), DateTime(2026, 12, 10));
    expect(item.snoozedUntil, item.dueDate);
    expect(item.statusAt(item.dueDate!), ActionStatus.open);
  });

  test('micro-step commands write the step rows and leave the others alone', () async {
    await insertItem('g', card: 'card_b', goal: true);
    final slot = DateTime.utc(2026, 12, 2, 15);
    await withClock(Clock.fixed(t0), () async {
      await bus.dispatch(
        ScheduleMicroStep(commandId: 'c1', itemId: 'g', stepId: 'g_s1', slot: slot),
      );
      await bus.dispatch(const CompleteMicroStep(commandId: 'c2', itemId: 'g', stepId: 'g_s0'));
    });
    final goal = (await repo.byId('g'))!;
    expect(goal.microSteps.map((s) => s.id), ['g_s0', 'g_s1', 'g_s2'], reason: 'in order');
    expect(goal.microSteps[0].completed, isTrue);
    expect(goal.microSteps[1].scheduledSlot, slot);
    expect(goal.microSteps[2].completed, isFalse);
    expect(goal.microSteps[2].scheduledSlot, isNull);
    expect(await touched('card_b'), t0);
  });

  test('the command ids stay bounded at 64 in the database', () async {
    await insertItem('a1');
    await withClock(Clock.fixed(t0), () async {
      for (var i = 0; i < 70; i++) {
        await bus.dispatch(Complete(commandId: 'c$i', itemId: 'a1'));
      }
    });
    final ids = (await repo.byId('a1'))!.appliedCommandIds;
    expect(ids, hasLength(appliedCommandLimit));
    expect(ids.last, 'c69');
  });

  test('a command for an item that is gone is ignored', () async {
    expect(await bus.dispatch(const Complete(commandId: 'c1', itemId: 'nope')), isNull);
  });

  test('a failing write leaves the item and the card as they were', () async {
    await insertItem('a1');
    // Break the second statement of the transaction: the card update.
    await db.customStatement('''
      CREATE TRIGGER block_touch BEFORE UPDATE OF last_interacted_at ON cards
      BEGIN SELECT RAISE(ABORT, 'no touching'); END
    ''');
    await expectLater(
      withClock(Clock.fixed(t0), () => bus.dispatch(const Complete(commandId: 'c1', itemId: 'a1'))),
      throwsA(anything),
    );
    final item = (await repo.byId('a1'))!;
    expect(item.status, ActionStatus.open, reason: 'the item write was rolled back too');
    expect(item.appliedCommandIds, isEmpty);
    expect(await touched('card_a'), created);
  });

  test('watchAll carries the micro-steps and re-emits when a step changes', () async {
    await insertItem('g', card: 'card_b', goal: true);
    final seen = <List<ActionItem>>[];
    final sub = repo.watchAll().listen(seen.add);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(seen.last.single.microSteps, hasLength(3));
    await withClock(
      Clock.fixed(t0),
      () => bus.dispatch(const CompleteMicroStep(commandId: 'c1', itemId: 'g', stepId: 'g_s2')),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(seen.last.single.microSteps.last.completed, isTrue);
    await sub.cancel();
  });

  test('addUserTask stores an item of origin user on its card', () async {
    final task = await repo.addUserTask(cardId: 'card_a', title: 'Buy stamps', now: t0);
    expect(task.origin, ActionOrigin.user);
    expect(task.status, ActionStatus.open);
    expect(task.dueDate, isNull);
    expect(Ulid.isValid(task.id), isTrue);
  });

  test('random card and Grimoire commands on SQLite equal one fold of reduce (P5)', () async {
    final due = DateTime(2026, 12, 2).toUtc();
    for (final seed in List.generate(40, (i) => i)) {
      await db.delete(db.microSteps).go();
      await db.delete(db.actionItems).go();
      await insertItem('a1', due: due);
      await insertItem('a2');
      await insertItem('g', card: 'card_b', goal: true);
      final rng = Random(seed);
      final model = {for (final i in await repo.watchAll().first) i.id: i};
      var now = t0;
      final touchedAt = <String, DateTime>{};
      for (var step = 0; step < 30; step++) {
        now = now.add(Duration(minutes: rng.nextInt(60 * 30) - 60));
        final id = ['a1', 'a2', 'g'][rng.nextInt(3)];
        final cid = 'c${seed}_$step';
        final stepId = 'g_s${rng.nextInt(3)}';
        final command = <ActionCommand>[
          Complete(commandId: cid, itemId: id),
          Dismiss(commandId: cid, itemId: id),
          Reopen(commandId: cid, itemId: id),
          Snooze(
            commandId: cid,
            itemId: id,
            by: Duration(days: 1 + rng.nextInt(7)),
          ),
          Snooze(
            commandId: cid,
            itemId: id,
            by: Duration(minutes: rng.nextInt(600)),
          ),
          Reschedule(
            commandId: cid,
            itemId: id,
            to: now.add(Duration(hours: rng.nextInt(500))),
          ),
          ScheduleMicroStep(commandId: cid, itemId: id, stepId: stepId, slot: now),
          CompleteMicroStep(commandId: cid, itemId: id, stepId: stepId),
          UncompleteMicroStep(commandId: cid, itemId: id, stepId: stepId),
        ][rng.nextInt(9)];
        final before = model[id]!;
        final after = reduce(before, command, now);
        model[id] = after;
        if (changesActionState(before, after)) touchedAt[before.sourceCardId] = now.toUtc();
        await withClock(Clock.fixed(now), () => bus.dispatch(command));
        if (rng.nextInt(5) == 0) {
          // A duplicate delivery of the same command.
          await withClock(Clock.fixed(now), () => bus.dispatch(command));
        }
      }
      for (final item in model.values) {
        expect(await repo.byId(item.id), item, reason: 'seed $seed, ${item.id}');
      }
      for (final MapEntry(:key, :value) in touchedAt.entries) {
        expect(await touched(key), value, reason: 'seed $seed, $key');
      }
    }
  });
}
