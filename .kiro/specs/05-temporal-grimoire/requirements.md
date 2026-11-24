# Requirements Document — 05 Temporal Grimoire

## Introduction

This spec closes the loop from passive notes to real-world action (SRS Phase 6). It
covers:

- the shared ActionItem reducer that keeps card chips and the Grimoire in sync;
- the Temporal Grimoire screen (Smart Calendar + Living To-Do stream);
- one-tap overrides;
- the Anti-Procrastination Micro-Step Splitter;
- memory-attached notifications, Memory Echo resurfacing and demo triggers.

Extraction itself (Chronomancer and Scribe) is specified in spec 02.

## Glossary

- **ActionItem** — an extracted task, reminder or deadline linked to its source card.
- **Command** — one state change on an ActionItem (complete, dismiss, snooze, reschedule,
  reopen, scheduleMicroStep, completeMicroStep).
- **Working hours** — the user's default schedulable window: 09:00–21:00 local, with
  weekends included.

## Requirements

### Requirement 1: Single source of truth for task state

**User Story:** As a user, I want a task to look the same wherever I act on it, so that I
never see a task done on the card but open in the calendar.
**Traces:** REQ-BRW-03, REQ-ACT-02, PBT P5

#### Acceptance Criteria

1. THE system SHALL change ActionItem state only through one pure reducer
   `reduce(state, command, now)` in `vesper_core`, used by both card chips and the
   Grimoire.
2. THE reducer SHALL be idempotent: applying the same command twice SHALL equal applying it
   once.
3. FOR any interleaving of commands from the card and the Grimoire, applied in order, THE
   final state SHALL equal the state from applying the same ordered commands to one
   reducer (PBT P5).
4. A snooze SHALL strictly increase `dueDate` (`+1 day` / `+1 week` from
   `max(dueDate, now)`), and SHALL set status `snoozed` until the new due time, when
   the item reads as open again.
5. A dismiss ("Not a task") SHALL hide the item everywhere while keeping the source card
   unchanged.
6. EVERY state change SHALL update the source card's `lastInteractedAt`.

### Requirement 2: Smart Calendar

**User Story:** As a user, I want every extracted deadline and event in a calendar beside
its source, so that "Friday" shows me the actual flyer.
**Traces:** REQ-ACT-02 (1)

#### Acceptance Criteria

1. THE Grimoire SHALL provide Month and Week views populated with every open or snoozed
   item that has a `dueDate`, plus scheduled micro-steps.
2. WHEN the user selects a date THE day panel SHALL list that day's items, each paired with
   its source card preview (thumbnail, headline), one tap from the inspection view.
3. THE calendar SHALL mark overdue items and items due within 24 hours with a terracotta dot
   (and terracotta `accentText` for the date), with no other hue.
4. WHILE the layout is compact THE calendar SHALL show a week strip above the day list,
   with the month view one tap away. WHILE expanded or wider it SHALL show the month grid
   and the day panel side by side.

### Requirement 3: Living To-Do & Reminder stream

**User Story:** As a user, I want a clean task list grouped by when, so that I know what
to do today without having typed a single task.
**Traces:** REQ-ACT-02 (2)

#### Acceptance Criteria

1. THE Grimoire SHALL list open items grouped into **Today** (due today or overdue),
   **Upcoming** (due later) and **Someday** (no due date), each sorted by due date then
   creation time.
2. EACH row SHALL show the title, its context snippet, the due chip, and a link to the
   source card.
3. Completed items SHALL collapse into a "Done today" footer with Undo.

### Requirement 4: One-tap overrides

**User Story:** As a user, I want to fix the AI's guesses in one tap, so that the system
helps without nagging.
**Traces:** REQ-ACT-02 (3), GR-06

#### Acceptance Criteria

1. EVERY item SHALL offer one-tap Complete, Snooze `+1 day`, Snooze `+1 week`, Reschedule
   (date/time picker) and Dismiss ("Not a task"), on rows and calendar entries alike.
2. NO override SHALL require filling a form, and NO confirmation dialog SHALL appear. Undo
   is offered for 5 seconds instead.
3. THE Grimoire SHALL offer an optional "Add task" affordance, which SHALL never be the
   only way tasks appear.

### Requirement 5: Anti-Procrastination Micro-Step Splitter (Innovation #11)

**User Story:** As a student facing a huge vague goal, I want it broken into tiny
10-minute starts on my calendar, so that I actually begin.
**Traces:** REQ-ACT-03, PBT P8

#### Acceptance Criteria

1. WHEN an item is marked `isGoal` by the Chronomancer THE item SHALL show a "Split into
   micro-steps" action, and SHALL show proposed steps immediately if the crew already
   returned them.
2. THE splitter SHALL produce 3–5 concrete steps of exactly 10 minutes each, phrased as
   starter actions (verb first).
3. WHEN the user accepts THE scheduler SHALL place the steps in free slots within working
   hours, starting from the next half-hour, one per day by default (option: "all today"),
   never overlapping each other or existing scheduled items (PBT P8).
4. Placed steps SHALL appear in the calendar and the to-do stream, and completing all of
   them SHALL offer to complete the parent goal.
5. IF the crew is unavailable THE splitter SHALL use a local template (open materials →
   outline → first small piece → review) adapted with the goal's keywords.

### Requirement 6: Notification Center and memory-attached alerts

**User Story:** As a user, I want reminders that tell me why and link to the original
memory, so that a notification is useful on its own.
**Traces:** REQ-ACT-04

#### Acceptance Criteria

1. THE header SHALL show a Notification Bell with an unread count, opening a Notification
   Center listing events newest first.
2. EVERY deadline or expiry notification SHALL include the title, a 1-sentence context line
   with the capture date and source format, and a jump link that opens the source card
   (for example "Due tomorrow: Cancel Adobe trial — from your screenshot on Nov 18").
3. THE system SHALL generate events at 24 hours and 1 hour before each due date, and at
   1 hour and 10 minutes before each expiry.
4. WHERE the browser grants permission THE web app SHALL also raise Web Notifications for
   due events while it's open. WHERE the platform allows THE mobile app SHALL schedule
   local notifications. Permission SHALL be requested only from the bell (never on launch).
5. Tapping a system notification SHALL open the app on the source card.

### Requirement 7: Memory Echo resurfacing

**User Story:** As a user, I want occasional gentle nudges about forgotten clusters, so
that saved ideas get used.
**Traces:** REQ-ACT-04, REQ-SYN-02

#### Acceptance Criteria

1. AT most once every 3 days THE system SHALL create one Memory Echo digest when 3 or more
   cards on one topic (or a thread cluster) were saved within 7 days and haven't been
   opened since (for example "You saved 3 links about UI design this week — review or
   compile them?").
2. THE digest SHALL offer "Review" (opens the cards as a filtered search) and "Compile"
   (opens spec 04 Compile with those cards selected).
3. THE system SHALL NOT send Memory Echo events as push or system notifications. They are
   in-app only.

### Requirement 8: Demo triggers

**User Story:** As a judge, I want to preview notifications and expiry right now, so that I
can evaluate them in a 5-minute session.
**Traces:** REQ-ACT-04 (demo), REQ-DEMO-02

#### Acceptance Criteria

1. THE Settings screen SHALL include a "Séance Demo Controls" panel with: "Send a
   memory-attached notification now", "Create a note that expires in 60 seconds", "Run
   Serendipity Shuffle", and "Trigger Memory Echo".
2. EACH trigger SHALL use the real code paths (notification service, expiry sweeper,
   picker, echo builder) rather than mock visuals.
