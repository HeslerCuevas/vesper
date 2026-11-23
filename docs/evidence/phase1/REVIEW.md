# Phase 1 reviews

Two independent reviewers saw only the screenshots in this folder, with no access to the
code or the builder's context: a Design Critique run and a first-run judge run (the
`vesper-first-run-judge` brief). Both are heuristic and neither could test hover, focus or
motion from still images. The judge run made no tool calls, so its report is treated as
opinion: every point below was checked against the screenshots before acting on it.

## Fixed

| Finding | Fix |
|---|---|
| The active tab had no terracotta underline (it rendered 0 dp wide inside a row) | The underline now takes its label's width. Test: `the active tab has a terracotta underline as wide as its label` |
| No Capture entry on phones (a ux-guardrail requirement) | A terracotta Capture button in the phone top bar scrolls to the capture card and focuses it. Test: `phones have a Capture button...` |
| Switch off-state outline too faint (about 1.5:1) | One theme rule, about 3.6:1; the two local overrides were removed |
| Drawer divider above the Pin row ran edge to edge, the title divider was inset | Both inset the same |
| Sidebar Recent labels started 5 px left of the nav labels, and a long title left a lone "F" on a line | Same icon column width, titles stay on one line with an ellipsis |
| The drawer opened on a note about to fade away | It opens on the newest permanent memory. Test: `the drawer skips a note that is about to fade away` |

## Declined, with the reason

- **Mist reads as a glow, remove the vignette and corner marks (major).** The mist is the
  designed, tested mechanic (design-system.md, mechanic 1): an inner haze in the margins,
  at most 4% under the text, plus two or three 1 dp frost strokes under 16% alpha. It is
  inside the card and never outside, so it is not the banned outer glow. Kept as designed.
- **Misted text is about 4:1 and timestamps 3.3:1.** The reviewer estimated from
  anti-aliased pixels. Rendered contrast is computed, not estimated: the worst case is
  4.63:1 (`test/fx/decay_card_test.dart`, `packages/vesper_core` PBT at 300 runs).
- **Mobile header buttons are 32 px.** The visual is 32 dp and the hit area is 48 dp
  (`responsive.md`).
- **Mobile heading differs from the desktop greeting.** Deliberate: the phone reference
  screen has a fixed headline, the desktop one greets by time of day.
- **Unclear names (Grimoire, Astral Sea, Dossiers), no concept line on the first screen,
  no play button on voice cards, no month dividers, search "by meaning".** Real product
  gaps, scheduled in later specs: navigation copy and the first-run story in spec 05
  (demo), playback in spec 03, search in spec 04.
- **Orphan card in the last row, duplicate Capture buttons, 1280x720 hero height.** Left as
  is; the desktop reference has the same structure.

## Not evaluated by either reviewer

Hover, keyboard focus rings and the mist drift were checked in widget tests, not in these
frames. The two reviewers could not open every screenshot, so a few captures were not seen
by them.
