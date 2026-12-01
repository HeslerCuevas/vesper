# Implementation Plan — 05 Temporal Grimoire

Target window: **Nov 30 – Dec 1, 2026**. Task 1 (the reducer) is pulled forward to
Nov 28 because spec 03 chips depend on it. Each top-level task ends with a commit pushed
to `develop`.

- [x] 1. ActionItem reducer and command bus
  - [x] 1.1 `ActionCommand` sealed hierarchy and `reduce()` (idempotent via `appliedCommandIds`, snooze from `max(dueDate, now)`, derived open-after-snooze)
    - _Requirements: 1.1, 1.2, 1.4, 1.5_
  - [x] 1.2 PBT **P5 (stateful)**: card/Grimoire interleavings converge with a single fold, re-applying a command is a no-op, and snooze strictly increases `dueDate`
    - _Requirements: 1.2, 1.3, 1.4_
  - [x] 1.3 `ActionCommandBus` + `ActionItemRepository` (one transaction per command, touches the source card's `lastInteractedAt`)
    - _Requirements: 1.1, 1.6_

- [x] 2. Grimoire screen
  - [x] 2.1 Responsive layout (two-pane on expanded+, week strip + list on compact)
    - _Requirements: 2.4_
  - [x] 2.2 `CalendarMonth` and week view with ember/overdue/micro-step dots
    - _Requirements: 2.1, 2.3_
  - [x] 2.3 `DayPanel` with `SourceCardPeek` → inspection view
    - _Requirements: 2.2_
  - [x] 2.4 `TodoStream` (Today / Upcoming / Someday, midnight rollover, "Done today" with Undo)
    - _Requirements: 3.1, 3.2, 3.3_
  - [x] 2.5 One-tap overrides on rows and entries (Complete, +1 day, +1 week, Reschedule, Dismiss), swipe on compact, 5 s Undo, optional "Add task"
    - _Requirements: 4.1, 4.2, 4.3_
  - [x] 2.6 Widget tests at 390×844 and 1440×900, plus a chip ↔ Grimoire same-frame sync test
    - _Requirements: 1.3, 2.4_

- [x] 3. Micro-Step Splitter
  - [x] 3.1 `SlotFinder.placeSteps` + PBT **P8**
    - _Requirements: 5.3_
  - [x] 3.2 "Split into micro-steps" UI with proposed steps (crew output, `compile` microsteps mode, or the local template), accept → schedule commands
    - _Requirements: 5.1, 5.2, 5.5_
  - [x] 3.3 Micro-steps in the calendar and to-dos, and the "complete the goal?" prompt when all are done
    - _Requirements: 5.4_

- [x] 4. Notifications
  - [x] 4.1 `NotificationScheduler` (idempotent event generation for deadlines and expiries, context lines)
    - _Requirements: 6.2, 6.3_
  - [x] 4.2 Bell + Notification Center (unread count, newest first, jump links)
    - _Requirements: 6.1, 6.2_
  - [x] 4.3 Web Notifications (permission from the bell only, click → `/card/:id`)
    - _Requirements: 6.4, 6.5_
  - [x] 4.4 Mobile local notifications (zoned schedule, deep link)
    - _Requirements: 6.4, 6.5_
  - [x] 4.5 Scheduler tests with a fake clock (recompute idempotence, timezone change)
    - _Requirements: 6.3_

- [x] 5. Memory Echo
  - [x] 5.1 `EchoBuilder` (≤ once per 3 days, ≥ 3 unopened cards per topic/thread in 7 days, in-app only) with Review and Compile actions
    - _Requirements: 7.1, 7.2, 7.3_

- [x] 6. Séance Demo Controls
  - [x] 6.1 Settings panel with the four triggers using the real code paths
    - _Requirements: 8.1, 8.2_

- [ ] 7. Phase checkpoint
  - [ ] 7.1 End-to-end: a seeded flyer's concert shows on the right calendar day beside the flyer; completing on the card reflects in the Grimoire; the seeded goal splits into scheduled steps; the demo notification jumps to its card
  - [ ] 7.2 Commit, push to `develop`, and ask the user to open the `develop → main` PR
