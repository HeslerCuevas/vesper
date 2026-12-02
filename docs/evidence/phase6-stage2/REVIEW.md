# Spec 06 stage 2: first-run review and polish evidence

Stills are written by `app/test/evidence/phase6_stage2_test.dart`:

    cd app
    VESPER_EVIDENCE_DIR=../docs/evidence/phase6-stage2/<folder> flutter test test/evidence/phase6_stage2_test.dart

## The `vesper-first-run-judge` run (task 4.5)

`judge-round1/` holds what the judge saw: the first-run stream at 1280x720, 1440x900 and 390x844, the
Astral Sea at two sizes, the Compile bar and the phone Notification Center. The judge was spawned in a
fresh session with no project, memory or builder context, and was given only those stills and five goals.

It made no tool calls, so it may not have opened every image. Its report is treated as opinion: each point
was checked against the stills before acting, as in `docs/evidence/phase1/REVIEW.md`.

Checked and true on the stills:

| Judge finding | Verdict |
|---|---|
| The detail pane is open on a note before the user has done anything, so the first screen looks like someone else's data | True at 1280x720 and 1440x900 |
| The hint reads "Write a memory in a sente..." at 1280x720 | True |
| The Astral Sea has no legend: dots, constellations and the lettered seals are unexplained | True |
| "Good morning." is missing at 1280x720 | True, and on purpose: the welcome strip speaks first on a short screen |
| `Expires in 08:00` does not say minutes | True, left as is: the mm:ss countdown is Requirement 5 of spec 03 and tested |
| "Grimoire" and "Dossiers" say nothing about what is inside | Already answered on each screen by its own subtitle; not changed |
| Faint grey body text hurts readability | Not supported: every text run measures at least 4.5:1 in `test/a11y` |
| An unlabeled feather mark on the phone Astral Sea | True: it is today's Serendipity bottle (it has a screen-reader name). Not changed |

### The top 3 fixes, applied

1. **No stranger's note on the first screen.** While the welcome strip is up the drawer does not open
   on its own; it says "Choose a memory to read it here." (`stream_screen.dart`).
2. **The Astral Sea explains itself.** One caption under the count: "Each dot is a memory, and nearby dots
   are related. A seal is a person." (`astral_sea_screen.dart`).
3. **The capture hint is never cut.** A field in a half-width bar shows "Write a memory" whole instead of
   the long hint truncated (`capture_widgets.dart`).

`judge-round2/` is the same set after the fixes.

## First-viewport order (Requirement 4.2)

With the welcome strip up, the stream opens on All memories as one flat grid in this order: the memory
about to expire (its ember), a voice note (its waveform), a memory with a contradiction badge, a memory
that has begun to fade, then everything else newest first. At 1280x720 the first two are fully on screen
with the capture bar; the second row's top shows. The contradiction badge sits at the bottom corner of
its card, so at 1280x720 it is just below the fold, and at 1440x900 as well. Dismissing the strip restores
the date order.
