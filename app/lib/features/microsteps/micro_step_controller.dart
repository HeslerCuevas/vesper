import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../data/actions/action_command_bus.dart';
import '../../data/microsteps/micro_steps_api.dart';
import '../actions/action_providers.dart';
import '../actions/action_text.dart';
import '../capture/context_stamper.dart' show apiBaseUrlProvider;

/// The backend's micro-step service, or null when the build has none. Tests override it.
final microStepsApiProvider = Provider<MicroStepsApi?>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return baseUrl.isEmpty ? null : HttpMicroStepsApi(baseUrl: baseUrl);
});

/// Where proposed steps came from.
enum StepSource {
  /// The Chronomancer's own steps, already on the goal.
  crew,

  /// `POST /v1/compile` in `microsteps` mode.
  service,

  /// The offline template. The splitter labels these "Suggested".
  local,
}

enum SplitStatus { idle, loading, scheduling }

@immutable
class SplitState {
  const SplitState({
    this.status = SplitStatus.idle,
    this.titles = const [],
    this.source = StepSource.crew,
    this.spread = Spread.oneDaily,
    this.notice,
  });

  final SplitStatus status;

  /// Steps proposed by the service or the template, not yet on the goal. Empty while the
  /// goal's own steps are the proposal.
  final List<String> titles;
  final StepSource source;
  final Spread spread;

  /// A sentence about what the last accept did ("4 steps scheduled, the first tomorrow at
  /// 9:00 AM").
  final String? notice;

  SplitState copyWith({
    SplitStatus? status,
    List<String>? titles,
    StepSource? source,
    Spread? spread,
    String? notice,
    bool clearNotice = false,
  }) => SplitState(
    status: status ?? this.status,
    titles: titles ?? this.titles,
    source: source ?? this.source,
    spread: spread ?? this.spread,
    notice: clearNotice ? null : (notice ?? this.notice),
  );
}

/// The Micro-Step Splitter of one goal (spec 05, Requirement 5): proposes 3 to 5 ten-minute
/// steps, and on accept puts them on the calendar through `ScheduleMicroStep` commands.
class MicroStepSplitter extends Notifier<SplitState> {
  MicroStepSplitter(this.itemId);

  final String itemId;

  @override
  SplitState build() => const SplitState();

  void setSpread(Spread spread) => state = state.copyWith(spread: spread);

  /// Drops the proposal made by the service or the template. The goal's own steps stay.
  void cancel() => state = state.copyWith(titles: const [], clearNotice: true);

  void dismissNotice() => state = state.copyWith(clearNotice: true);

  /// Asks for steps for [goal]: the service first, the local template when it cannot help.
  Future<void> propose(ActionItem goal) async {
    if (state.status == SplitStatus.loading) return;
    state = state.copyWith(status: SplitStatus.loading, clearNotice: true);
    final api = ref.read(microStepsApiProvider);
    List<String>? titles;
    var source = StepSource.service;
    if (api != null) {
      try {
        titles = await api.propose(
          title: goal.title,
          contextSnippet: goal.contextSnippet,
          now: clock.now(),
        );
      } on MicroStepsException {
        titles = null;
      }
    }
    if (titles == null) {
      titles = LocalMicroSteps.forGoal(goal.title);
      source = StepSource.local;
    }
    state = state.copyWith(status: SplitStatus.idle, titles: titles, source: source);
  }

  /// Accepts the proposal: stores the steps when the goal has none, then places the ones
  /// not yet on the calendar in free slots, one `ScheduleMicroStep` each.
  Future<void> accept(ActionItem goal) async {
    if (state.status == SplitStatus.scheduling) return;
    state = state.copyWith(status: SplitStatus.scheduling, clearNotice: true);
    final bus = ref.read(actionCommandBusProvider);
    try {
      final now = clock.now();
      var stored = ref
          .read(allActionItemsProvider)
          .value
          ?.where((i) => i.id == goal.id)
          .firstOrNull;
      stored ??= goal;
      if (stored.microSteps.isEmpty && state.titles.isNotEmpty) {
        await bus.dispatch(
          AddMicroSteps(
            commandId: ActionCommandIds.next(),
            itemId: goal.id,
            steps: [
              for (final (i, title) in state.titles.take(AddMicroSteps.maxSteps).indexed)
                MicroStep(id: '${goal.id}_s$i', title: title),
            ],
          ),
        );
      }
      // Read back what is stored: the steps are now there, with their ids.
      final all = ref.read(allActionItemsProvider).value ?? const <ActionItem>[];
      final current = (await ref.read(actionItemRepositoryProvider).byId(goal.id)) ?? stored;
      final toPlace = [
        for (final s in current.microSteps)
          if (s.scheduledSlot == null && !s.completed) s,
      ];
      final slots = SlotFinder.placeSteps(
        count: toPlace.length,
        from: now,
        busy: SlotFinder.busyFor(all),
        spread: state.spread,
      );
      for (final (i, slot) in slots.indexed) {
        await bus.dispatch(
          ScheduleMicroStep(
            commandId: ActionCommandIds.next(),
            itemId: goal.id,
            stepId: toPlace[i].id,
            slot: slot.start.toUtc(),
          ),
        );
      }
      final left = toPlace.length - slots.length;
      state = SplitState(spread: state.spread, notice: _noticeFor(slots, left, now));
    } on Object {
      state = state.copyWith(
        status: SplitStatus.idle,
        notice: 'The steps could not be saved. Try again.',
      );
    }
  }

  static String _noticeFor(List<Slot> slots, int left, DateTime now) {
    final unplaced = left <= 0
        ? ''
        : ' ${left == 1 ? 'One step stays' : '$left steps stay'} in Someday.';
    if (slots.isEmpty) return 'No free time in the next two weeks.$unplaced';
    final first = dueWords(slots.first.start, DueGranularity.time, now: now);
    final n = slots.length;
    return '$n ${n == 1 ? 'step' : 'steps'} scheduled, the first $first.$unplaced';
  }
}

final microStepSplitterProvider = NotifierProvider.autoDispose
    .family<MicroStepSplitter, SplitState, String>(MicroStepSplitter.new);

/// Goals whose "Complete the parent goal?" prompt the person put away with "Not yet".
class DeferredGoalPrompts extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void defer(String itemId) => state = {...state, itemId};
}

final deferredGoalPromptsProvider = NotifierProvider<DeferredGoalPrompts, Set<String>>(
  DeferredGoalPrompts.new,
);
