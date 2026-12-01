import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/microsteps/micro_steps_api.dart';
import 'package:vesper/features/grimoire/task_row.dart';
import 'package:vesper/features/grimoire/todo_stream.dart';
import 'package:vesper/features/microsteps/micro_step_controller.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 05 task 3: the Micro-Step Splitter on goals (Requirement 5), through the real command
/// bus and an in-memory vault. "Now" is Wednesday, Nov 19 2025, 9:30 PM local, after the
/// working hours, so the first free slot is 9:00 AM tomorrow in any time zone.
var _now = DateTime(2025, 11, 19, 21, 30);

class FakeMicroStepsApi implements MicroStepsApi {
  FakeMicroStepsApi({this.steps, this.fail = false});

  final List<String>? steps;
  final bool fail;
  final goals = <String>[];

  @override
  Future<List<String>> propose({
    required String title,
    String contextSnippet = '',
    required DateTime now,
  }) async {
    goals.add(title);
    if (fail) throw const MicroStepsException('offline');
    return steps!;
  }
}

void splitter(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      _now = DateTime(2025, 11, 19, 21, 30);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await withClock(Clock(() => _now), () => body(tester));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

ActionItemsCompanion goalRow(String id, String title) => ActionItemsCompanion.insert(
  id: id,
  sourceCardId: 'plan',
  title: title,
  status: 'open',
  origin: 'chronomancer',
  appliedCommandIds: const [],
  isGoal: const Value(true),
  createdAt: DateTime(2025, 11, 19, 12).toUtc(),
  updatedAt: DateTime(2025, 11, 19, 12).toUtc(),
);

Future<VesperDatabase> pumpGoals(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Future<void> Function(VesperDatabase db)? seed,
}) async {
  final db = memoryDatabase();
  await tester.runAsync(() async {
    await storeAll(CardRepository(db, MediaStore(db)), [
      makeCard(
        'plan',
        createdAt: DateTime(2025, 11, 19, 20),
        headline: 'Thesis plan',
        text: 'Learn Spanish and write the thesis.',
      ),
    ]);
    await seed?.call(db);
  });
  await pumpVesper(tester, database: db, overrides: overrides);
  await settle(tester);
  containerOf(tester).read(routerProvider).go('/grimoire');
  await settle(tester);
  return db;
}

Future<List<MicroStepRow>> storedSteps(WidgetTester tester, VesperDatabase db, String goal) async {
  return (await tester.runAsync(
    () =>
        (db.select(db.microSteps)
              ..where((s) => s.actionItemId.equals(goal))
              ..orderBy([(s) => OrderingTerm.asc(s.ord)]))
            .get(),
  ))!;
}

Finder inTodo(Finder f) => find.descendant(of: find.byType(TodoStream), matching: f);

Future<void> tapText(WidgetTester tester, String label) async {
  final target = inTodo(find.text(label));
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

void main() {
  splitter('a goal with no steps offers Split into micro-steps; the template is "Suggested"', (
    tester,
  ) async {
    final db = await pumpGoals(
      tester,
      seed: (db) async => db.into(db.actionItems).insert(goalRow('learn', 'Learn Spanish')),
    );
    expect(inTodo(find.text('Split into micro-steps')), findsOneWidget);

    await tapText(tester, 'Split into micro-steps');
    expect(inTodo(find.text('Suggested steps')), findsOneWidget);
    expect(inTodo(find.text('Open your notes and materials for Spanish')), findsOneWidget);
    expect(
      inTodo(find.text('Review what you did and note the next step for Spanish')),
      findsOneWidget,
    );
    expect(
      await storedSteps(tester, db, 'learn'),
      isEmpty,
      reason: 'nothing is saved until accepted',
    );

    await tapText(tester, 'Schedule steps');
    final steps = await storedSteps(tester, db, 'learn');
    expect(steps.length, 4);
    expect(steps.map((s) => s.minutes).toSet(), {10});
    expect(
      [for (final s in steps) s.slotStart!.toLocal()],
      [for (var d = 20; d < 24; d++) DateTime(2025, 11, d, 9)],
      reason: 'one a day from the next working morning',
    );
    expect(
      inTodo(find.textContaining('4 steps scheduled, the first tomorrow at 9:00 AM')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  splitter('steps from the service are listed as proposed, and "All today" packs them in a row', (
    tester,
  ) async {
    final api = FakeMicroStepsApi(
      steps: ['Pick a topic', 'List three sources', 'Write the first paragraph'],
    );
    final db = await pumpGoals(
      tester,
      overrides: [microStepsApiProvider.overrideWithValue(api)],
      seed: (db) async => db.into(db.actionItems).insert(goalRow('paper', 'Write the paper')),
    );
    await tapText(tester, 'Split into micro-steps');
    expect(api.goals, ['Write the paper']);
    expect(inTodo(find.text('Proposed steps')), findsOneWidget);
    expect(inTodo(find.text('Pick a topic')), findsOneWidget);

    await tapText(tester, 'All today');
    await tapText(tester, 'Schedule steps');
    final steps = await storedSteps(tester, db, 'paper');
    expect(
      [for (final s in steps) s.slotStart!.toLocal()],
      [DateTime(2025, 11, 20, 9), DateTime(2025, 11, 20, 9, 30), DateTime(2025, 11, 20, 10)],
    );
  });

  splitter('when the service fails the template steps appear', (tester) async {
    final api = FakeMicroStepsApi(fail: true);
    await pumpGoals(
      tester,
      overrides: [microStepsApiProvider.overrideWithValue(api)],
      seed: (db) async => db.into(db.actionItems).insert(goalRow('trip', 'Plan the trip')),
    );
    await tapText(tester, 'Split into micro-steps');
    expect(inTodo(find.text('Suggested steps')), findsOneWidget);
    expect(inTodo(find.text('Outline the main parts of the trip')), findsOneWidget);
  });

  splitter('steps the crew already returned show at once, and scheduling places them', (
    tester,
  ) async {
    final db = await pumpGoals(
      tester,
      seed: (db) async {
        await db.into(db.actionItems).insert(goalRow('thesis', 'Write the thesis'));
        for (final (i, t) in [
          'Open the draft',
          'List the chapters',
          'Write one paragraph',
        ].indexed) {
          await db
              .into(db.microSteps)
              .insert(
                MicroStepsCompanion.insert(
                  id: 'thesis_s$i',
                  actionItemId: 'thesis',
                  ord: i,
                  title: t,
                ),
              );
        }
      },
    );
    expect(inTodo(find.text('Split into micro-steps')), findsNothing);
    expect(inTodo(find.text('3 steps are not on the calendar yet.')), findsOneWidget);
    expect(inTodo(find.text('Open the draft')), findsOneWidget);

    await tapText(tester, 'Schedule steps');
    final steps = await storedSteps(tester, db, 'thesis');
    expect(steps.map((s) => s.slotStart!.toLocal().day), [20, 21, 22]);
    expect(steps.map((s) => s.title), [
      'Open the draft',
      'List the chapters',
      'Write one paragraph',
    ]);
  });

  splitter('placed steps show in the to-do stream, and do not overlap an existing step', (
    tester,
  ) async {
    final db = await pumpGoals(
      tester,
      seed: (db) async {
        await db.into(db.actionItems).insert(goalRow('a', 'Goal A'));
        await db.into(db.actionItems).insert(goalRow('b', 'Goal B'));
        await db
            .into(db.microSteps)
            .insert(
              MicroStepsCompanion.insert(
                id: 'a_s0',
                actionItemId: 'a',
                ord: 0,
                title: 'First move of A',
                slotStart: Value(DateTime(2025, 11, 20, 9).toUtc()),
              ),
            );
        await db
            .into(db.microSteps)
            .insert(
              MicroStepsCompanion.insert(
                id: 'b_s0',
                actionItemId: 'b',
                ord: 0,
                title: 'First move of B',
              ),
            );
      },
    );
    // Goal A's step is at 9:00 tomorrow, listed under Upcoming.
    expect(inTodo(find.byType(StepRow)), findsOneWidget);
    expect(inTodo(find.textContaining('First move of A')), findsWidgets);

    await tapText(tester, 'Schedule steps');
    final step = (await storedSteps(tester, db, 'b')).single;
    expect(step.slotStart!.toLocal(), DateTime(2025, 11, 20, 9, 30), reason: '9:00 is taken');
    expect(inTodo(find.byType(StepRow)), findsNWidgets(2));
  });

  splitter('when every step is done it asks to complete the parent goal', (tester) async {
    final db = await pumpGoals(
      tester,
      seed: (db) async {
        await db.into(db.actionItems).insert(goalRow('fin', 'Finish the report'));
        for (final i in [0, 1, 2]) {
          await db
              .into(db.microSteps)
              .insert(
                MicroStepsCompanion.insert(
                  id: 'fin_s$i',
                  actionItemId: 'fin',
                  ord: i,
                  title: 'Step $i',
                  completed: const Value(true),
                ),
              );
        }
      },
    );
    expect(inTodo(find.text('Complete the parent goal?')), findsOneWidget);

    await tapText(tester, 'Not yet');
    expect(inTodo(find.text('Complete the parent goal?')), findsNothing);
    expect(inTodo(find.text('Finish the report')), findsOneWidget, reason: 'the goal stays open');

    // A second goal's prompt completes it.
    await tester.runAsync(() => db.into(db.actionItems).insert(goalRow('fin2', 'Ship the demo')));
    await tester.runAsync(
      () => db
          .into(db.microSteps)
          .insert(
            MicroStepsCompanion.insert(
              id: 'fin2_s0',
              actionItemId: 'fin2',
              ord: 0,
              title: 'Only step',
              completed: const Value(true),
            ),
          ),
    );
    await settle(tester);
    await tapText(tester, 'Complete goal');
    final row = await tester.runAsync(
      () => (db.select(db.actionItems)..where((a) => a.id.equals('fin2'))).getSingle(),
    );
    expect(row!.status, 'completed');
  });
}
