# Design Document — 05 Temporal Grimoire

## Overview

```
Card ActionChips ─┐                         ┌─► Grimoire (Calendar, To-Do stream)
Grimoire rows ────┼─► ActionCommandBus ─► ActionItemReducer (vesper_core, pure)
Calendar entries ─┘        │                     │
                           │                     ▼
                           │            ActionItemRepository (Drift, one tx per command)
                           │                     │  reactive queries
                           ▼                     ▼
                   NotificationScheduler   all views update in the same frame
                   (events, web/local push)
MicroStepSplitter ─► SlotFinder (vesper_core) ─► scheduleMicroStep commands
EchoBuilder (daily check) ─► NotificationEvent(resurface_digest)
```

## ActionItem reducer (`vesper_core/src/tasks/task_reducer.dart`)

```dart
sealed class ActionCommand { String get itemId; String get commandId; }
// Complete, Dismiss, Reopen, Snooze(by: Duration), Reschedule(to: DateTime),
// ScheduleMicroStep(stepId, slot), CompleteMicroStep(stepId), UncompleteMicroStep(stepId)

ActionItem reduce(ActionItem item, ActionCommand cmd, DateTime now);
```

- Pure and total: an invalid transition (for example `Snooze` on a dismissed item)
  returns the item unchanged.
- Idempotence: each item keeps `appliedCommandIds` (a bounded LRU of 64). A repeated
  `commandId` is a no-op. The UI generates a fresh `commandId` per tap, so a double tap
  that reaches the bus twice applies once.
- Snooze: `dueDate = max(dueDate ?? now, now) + by`, `status = snoozed`,
  `snoozedUntil = dueDate`. Status reads as `open` once `now ≥ snoozedUntil` (a derived
  getter, no timer needed).
- Reschedule: sets `dueDate`, status `open`.
- `Complete` → `completed` + `completedAt`. `Reopen` → `open`.
- Undo is a compensating command (`Reopen`, or `Reschedule` back), never a history
  rewrite.

**PBT P5 (stateful):** two command generators ("card" and "grimoire") emit arbitrary
commands for a shared set of items, interleaved randomly. The system under test applies
them through the real `ActionCommandBus` + an in-memory repository. The model applies the
same ordered list with `fold(reduce)`. Final states must be equal, and applying any
command a second time changes nothing. A separate property checks that snooze strictly
increases `dueDate`.

## Grimoire screen

- `GrimoireScreen` uses a two-pane layout on expanded/large (month grid 60%, day panel
  plus to-do stream 40%) and a single column on compact (week strip → day list → to-do
  groups; Month opens in a sheet).
- `CalendarMonth`: a custom grid (no third-party calendar package), 6 rows × 7 columns.
  Each day cell shows up to 3 small dots (terracotta for items due within 24 h or overdue, stone for the rest, a hollow ring for micro-steps),
  micro-steps), and "+N" beyond that.
- `DayPanel`: items for the selected day, each with a `SourceCardPeek` (thumbnail or
  modality glyph + headline). Tapping it opens the inspection view.
- `TodoStream`: groups computed by the `todoGroupsProvider(now)` selector over the
  reactive query. `now` comes from a minute-granular clock provider, so groups roll over
  at midnight.
- Overrides: row trailing actions (Complete checkbox, a Snooze menu with two items,
  Reschedule date/time picker, Dismiss) and swipe gestures on compact. An Undo snackbar
  lasts 5 s.

## Micro-Step Splitter

- Source: the Chronomancer `microSteps` from digestion when `isGoal`. Otherwise, on
  demand, `POST /v1/compile` in `mode: microsteps` (same handler family, forced tool
  output `{steps: [{title}] (3..5)}`). Offline, `LocalMicroSteps` templates fill in the
  goal keywords.
- `SlotFinder` (`vesper_core/src/schedule/micro_steps.dart`):

```dart
List<Slot> placeSteps({required int count, required DateTime from, required List<Interval> busy,
  required WorkingHours hours, required Spread spread /* oneDaily | allToday */});
```

  It walks forward from `ceilToHalfHour(from)` in 30-minute candidates inside working
  hours, skipping any candidate whose `[t, t + 10 min)` overlaps `busy` or an
  already-placed step. `oneDaily` moves to the next day after each placement. It gives
  up after a 14-day horizon and returns fewer slots (the UI then offers "Someday").
- **PBT P8**: for random busy calendars and start instants, placed slots lie inside
  working hours, are 10 minutes long, don't overlap each other or `busy`, are strictly
  increasing, and `count` is honored when the horizon allows it.
- Busy intervals are existing scheduled micro-steps and timed due items (all-day
  deadlines don't block).

## Notifications

- `NotificationScheduler` recomputes upcoming events whenever action items or expiries
  change: `deadline` at −24 h and −1 h, and `expiry_warning` at −1 h and −10 min. Events
  are stored in the `notifications` table keyed by `(sourceId, kind, offset)`, so a
  recompute is idempotent.
- `contextLine` template: `"<relative due> · from your <format> on <MMM d>"` plus the
  card headline. It's written at event creation and refreshed if the item changes.
- Delivery:
  - **In-app**: the bell badge plus a toast when the app is in the foreground at
    `scheduledFor` (driven by a timer to the next event).
  - **Web**: the Notifications API through `package:web`. Permission is requested from
    the bell's "Enable browser alerts" button. Clicking a notification focuses the tab
    and navigates to `/card/:id`.
  - **Mobile**: `flutter_local_notifications` zoned schedules with the payload `cardId`.
    Tapping one deep-links through go_router.
- Memory Echo: `EchoBuilder` runs on app start/resume at most every 3 days. It groups
  unopened cards from the last 7 days by top topic tag or thread component, and needs at
  least 3 cards. It emits one `resurface_digest` event (in-app only).

## Demo controls

The `DemoControlsPanel` in Settings calls:

- `NotificationScheduler.fireNow(sampleEventFromSeed)`;
- `CardRepository.insertCapture` with text "Temporary demo note — self-destructs in 60
  seconds" and `expiresAt = now + 60 s` (the real sweeper and ash path);
- `SerendipityPicker.shuffle()`;
- `EchoBuilder.forceRun()`.

## Error handling

- Notification permission denied → in-app only, with a quiet hint in the bell.
- Timezone change while running → the scheduler recomputes all events on resume, and
  instants are stored in UTC.
- Micro-step generation fails → local template steps, labeled "Suggested".

## Testing strategy

- `vesper_core`: **P5** (stateful sync convergence + idempotence + snooze increase),
  **P8** (slot placement), and unit tables for grouping (Today/Upcoming/Someday) across
  midnight and DST.
- App: widget tests for the Grimoire at 390×844 and 1440×900, override flows with Undo,
  chip ↔ Grimoire sync (tap on the card and see it in the Grimoire in the same pump),
  a notification scheduler test with a fake clock, and the demo controls smoke test.
