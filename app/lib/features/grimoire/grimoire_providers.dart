import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../actions/action_providers.dart';

/// "Now" to the minute. The app clock ticks every 30 seconds; this only changes when the
/// minute does, so the to-do groups and the calendar marks roll over at midnight and at the
/// 24-hour mark without a rebuild every tick (spec 05, task 2.4).
final minuteNowProvider = Provider<DateTime>((ref) {
  final now = ref.watch(nowProvider);
  final micros = now.microsecondsSinceEpoch;
  return DateTime.fromMicrosecondsSinceEpoch(
    micros - micros % Duration.microsecondsPerMinute,
    isUtc: now.isUtc,
  );
});

/// The Living To-Do stream's groups: Today, Upcoming, Someday and Done today. Read from the
/// items as shown, so a tap on a card chip is in the stream in the same frame.
final todoGroupsProvider = Provider<TodoGroups>(
  (ref) => TodoGroups.of(ref.watch(shownActionItemsProvider), now: ref.watch(minuteNowProvider)),
);

/// Calendar entries by local day.
final calendarEntriesProvider = Provider<Map<DateTime, List<CalendarEntry>>>(
  (ref) =>
      CalendarIndex.byDay(ref.watch(shownActionItemsProvider), now: ref.watch(minuteNowProvider)),
);

/// The day the day panel shows (a local date at the start of the day).
class SelectedDayController extends Notifier<DateTime> {
  @override
  DateTime build() => CalendarDays.dayOf(clock.now());

  void select(DateTime day) => state = CalendarDays.dayOf(day);
}

final selectedDayProvider = NotifierProvider<SelectedDayController, DateTime>(
  SelectedDayController.new,
);

/// The month the grid shows (the first of the month).
class VisibleMonthController extends Notifier<DateTime> {
  @override
  DateTime build() => CalendarDays.monthOf(ref.read(selectedDayProvider));

  void show(DateTime month) => state = CalendarDays.monthOf(month);

  void step(int months) => state = CalendarDays.addMonths(state, months);
}

final visibleMonthProvider = NotifierProvider<VisibleMonthController, DateTime>(
  VisibleMonthController.new,
);

/// Whether the inspection view is open beside the Grimoire (desktop). Opening a source card
/// from a peek shows the pane; closing the memory (Esc) closes it again.
class GrimoireInspectingNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(selectedCardIdProvider, (_, id) {
      if (id == null && state) state = false;
    });
    return false;
  }

  void open() => state = true;

  void close() => state = false;
}

final grimoireInspectingProvider = NotifierProvider<GrimoireInspectingNotifier, bool>(
  GrimoireInspectingNotifier.new,
);
