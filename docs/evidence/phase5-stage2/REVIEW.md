# Phase 5 stage 2 review: Micro-Steps, Notifications, Memory Echo, Demo Controls

Stills are written by `app/test/evidence/phase5_stage2_test.dart` on the bundled Guest Vault, with
the clock fixed at Wed Dec 2 2026, 9:41 AM:

    cd app
    VESPER_EVIDENCE_DIR=../docs/evidence/phase5-stage2 flutter test test/evidence/phase5_stage2_test.dart

I read the 1440x900 and 390x844 stills by eye (design-critique pass, single evaluator). Brief: a
person triaging their own memories on a laptop or a phone, who wants a goal broken into starts, an
alert that says why, and a way to see all of it in five minutes.

## Overall read

Solid, close to ship: 0 catastrophes, 0 major left, 3 minor. The one major finding of the pass, the
toast, is fixed in this commit.

## What's working

- The goal panel reads in the order a person acts: the four steps, one plain line saying they are
  not on the calendar, then "One a day / All today / Schedule steps". The chosen spread has a filled
  surface and the rest do not, so the state is readable without a color.
- Notification rows are useful alone: title, one sentence ("Due tomorrow at 9:41 AM, from your note
  on Dec 2"), a quiet time, and one jump control that names the memory. The unread mark is the one
  terracotta dot; nothing else in the list uses a hue.
- The bell sits in the sidebar header on desktop and the top corner on a phone, and the badge count
  matches the unread dots.

## What I'd tighten

1. **Fixed: the toast was as tall as the screen.** In the first capture the toast was a 380 by 870
   slab down the middle of Settings: it hid the demo controls' text and would have swallowed taps
   beneath it. The row inside it took the full height it was offered. It is now wrapped in
   `IntrinsicHeight`, and the new still shows a 76 px card at the top (Minor after the fix, Major
   before).
2. **Minor: four "Someday" labels before anything is scheduled.** On the goal panel every step
   carries the same right-hand word, which repeats the caption below the list. One option is to show
   the label only once a step has a slot or is done.
3. **Minor: two identical Memory Echo rows after the demo.** The demo's "Trigger Memory Echo" makes a
   new digest each press, and the app already made one on start, so the center lists two with the
   same title. Consider replacing an unread digest of the same cluster instead of adding a second.
4. **Minor: the phone center has no close control.** It is a short sheet that closes by tapping
   outside or pressing back. A small grabber or a Close button would say so.

## Couldn't see

- Motion: the toast fade, the Ash Dissolve of the 60-second note and the Micro-Step placement are
  not judged from stills. The motion policy is tested, the feel is not.
- Real system alerts: Web Notifications and phone notifications cannot be captured here. They are
  covered by the fake notifier in tests and by the WebAssembly build compiling the web half.
- The browser permission prompt and the Android and iOS permission sheets.
