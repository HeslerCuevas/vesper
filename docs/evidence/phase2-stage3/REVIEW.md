# Phase 2 stage 3 design critique

Heuristic evaluation (Design Critique skill, mode A) of the eight screenshots in this folder:
a Brain Dump while recording, a Brain Dump child card, a Voice-to-Table card and a card digested
by the crew, each at 1280x720 and 390x844. The screenshots are Flutter widget-test renders at
2x, using the real crew-digested Guest Vault cards. Contrast and target sizes from screenshots are
estimates, not measurements. Behavior (playback, keyboard focus, screen reader order) is not
evaluable from still images and is covered by tests instead.

Brief: a person capturing a thought by voice and reading it back later; consumer app; desktop
and phone; late build.

## Fixed during this review

| Finding | Evidence | Severity | Fix |
| --- | --- | --- | --- |
| The table's last column was cut at the drawer edge with no cue that it scrolls | `voice-to-table-390x844.png` before the fix: "Commute" read "C" | 3 | The grid now shares the drawer width and wraps text. It scrolls sideways only when the columns cannot be 84 dp wide. |
| The waveform pressed against the Play button | `brain-dump-child-390x844.png` before the fix | 2 | Drawer waveform 36 to 26 bars. |
| Both the Brain Dump control and the microphone were tinted active while recording | `brain-dump-recording-390x844.png` before the fix | 2 | Only the Brain Dump control stays lit. The microphone is a plain stop. |
| The drawer showed the user's words and then a near copy as the summary | `digested-card-390x844.png` before the fix | 2 | A summary that restates the raw words is shown once (`restates` in `card_text.dart`). |
| Crew summaries said "The user opened the window" | `digested-card-1280x720.png` before the fix | 2 | Archivist prompt now forbids "the user" and "the speaker". Eval and seed re-run. |

## Remaining observations

- Visual and hierarchy: the serif title, quiet caption and single terracotta Capture control keep
  one clear focal point in all eight frames. No all-caps pills or badges on resting cards. The
  table icon on the apartments card is the only mark (`voice-to-table-1280x720.png`).
- Brain Dump while recording: the timer, the live warm-stone waveform and the one-line hint are
  all visible at both sizes. The hint wraps to two lines at 390 wide and stays readable.
  The timer shows elapsed time only. "of 10:00" is in the screen reader label, not on screen.
  Severity 1, left as is: the hint states the 10 minute limit.
- Child card: "A part of a Brain Dump, 0:11 to 0:22." tells the user what they are hearing.
  "Play this part" is explicit. Not evaluated: the playing state (needs runtime).
- Table: unknown cells read as an em dash in the muted color, so a gap is not mistaken for a
  value. Header weight and hairline rules separate the header from the rows without fills.
- Estimated target sizes: Play, Edit and the capture controls look at least 40 dp on phone.
  Not verified against 44 dp. Severity 1.
- Content: the card excerpt on the Brain Dump master cuts mid-sentence with an ellipsis
  ("Consider a field notebook with grid..."). Acceptable for a three-line excerpt.

## Not evaluated

Playback state, focus rings, screen reader order, reduced motion, and the airplane mode flow
(needs-runtime, needs-flow).
