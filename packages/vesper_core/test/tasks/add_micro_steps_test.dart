import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 05 task 3.2: `AddMicroSteps` gives a goal the steps a person accepted.
void main() {
  final now = DateTime.utc(2026, 12, 1, 12);

  ActionItem goal({List<MicroStep> steps = const [], ActionStatus status = ActionStatus.open}) =>
      ActionItem(
        id: 'g',
        sourceCardId: 'c',
        title: 'Learn Spanish',
        isGoal: true,
        status: status,
        microSteps: steps,
        origin: ActionOrigin.chronomancer,
        createdAt: DateTime.utc(2026, 11, 20),
        updatedAt: DateTime.utc(2026, 11, 20),
      );

  AddMicroSteps add(List<MicroStep> steps, {String id = 'c1'}) =>
      AddMicroSteps(commandId: id, itemId: 'g', steps: steps);

  List<MicroStep> proposed(int n) => [
    for (var i = 0; i < n; i++) MicroStep(id: 'g_s$i', title: 'Step $i'),
  ];

  test('adds the steps to a goal that has none, in order', () {
    final next = reduce(goal(), add(proposed(4)), now);
    expect([for (final s in next.microSteps) s.id], ['g_s0', 'g_s1', 'g_s2', 'g_s3']);
    expect(next.updatedAt, now);
    expect(next.appliedCommandIds, ['c1']);
  });

  test('is a no-op when the goal already has steps, so a second accept never doubles them', () {
    final first = reduce(goal(), add(proposed(3)), now);
    final second = reduce(first, add(proposed(3), id: 'c2'), now);
    expect(second.microSteps, first.microSteps);
    expect(changesActionState(first, second), isFalse);
  });

  test('keeps at most five steps, drops blank titles and duplicate ids', () {
    final steps = [
      ...proposed(4),
      const MicroStep(id: 'blank', title: '   '),
      const MicroStep(id: 'g_s0', title: 'Again'),
      const MicroStep(id: 'g_s4', title: '  Padded  '),
      const MicroStep(id: 'g_s5', title: 'Sixth'),
    ];
    final next = reduce(goal(), add(steps), now);
    expect(next.microSteps.length, 5);
    expect(next.microSteps.last.title, 'Padded');
    expect(next.microSteps.map((s) => s.id).toSet().length, 5);
  });

  test('changes nothing for a done goal or an empty proposal', () {
    final done = goal(status: ActionStatus.completed);
    expect(reduce(done, add(proposed(3)), now).microSteps, isEmpty);
    expect(reduce(goal(), add(const []), now).microSteps, isEmpty);
  });

  test('has no one-tap undo', () {
    expect(ActionUndo.compensate(goal(), add(proposed(3)), commandId: 'u'), isNull);
  });

  test('survives the JSON round trip the store uses', () {
    final next = reduce(goal(), add(proposed(3)), now);
    expect(ActionItem.fromJson(next.toJson()), next);
  });
}
