# Phase 2, stage 1: design critique

Screens seen (rendered from the real app with the bundled fonts, `test/evidence/phase2_stage1_test.dart`):
`bar-idle`, `bar-draft`, `bar-recording`, `divining` at 1280x720, and `dock-idle`, `dock-draft`,
`dock-recording`, `divining` at 390x844.

Brief assumed: a person capturing a passing thought quickly, on a phone or at a desk, in the
approved midnight-archival look. Capture must stay one doorway (GR-01) and never block (GR-02).
Evidence is rendered pixels, so contrast is stated from the tokens, not estimated from the image.

## Overall read

Solid, close to ship: 0 catastrophes, 0 major, 2 minor, 1 cosmetic. The capture surface reads as
part of the existing archive, and the digesting state stays quiet.

## What's working

- One doorway. The bar and the dock are the same four controls (attach, field, microphone, Capture)
  in the same order, so nothing changes shape between phone and desktop.
- The Divining state is one muted sentence-case line after the timestamp. A resting card carries no
  badge, pill or capital letters, and the line is the only change on the card.
- Recording replaces the field in place and keeps the microphone where the finger or cursor is.
  The waveform and timer sit where the text was, so nothing jumps.

## What I'd tighten

1. **Cards end in a hard edge above the capture band** (all screens, e.g. `bar-draft`: the Voice
   note title is cut mid-line). Minor. The solid canvas band is the right call, since the first
   render let cards show around the bar, but a clean cut through a card is abrupt. One option is
   to snap the scroll padding so cards rest above the band, or to soften the edge with a mist
   layer in `lib/fx` (gradients are only allowed there).
2. **The phone field is narrow once text wraps** (`dock-draft`: about 210 dp wide, five lines for
   one sentence). Minor. The dock gives 44 dp each to attach, microphone and send. Consider
   hiding the microphone while the draft has text, which returns 44 dp to the field.
3. **Two microphone glyphs while recording** (`bar-recording`, `dock-recording`: the voice icon at
   the left of the strip and the red microphone at the right). Cosmetic. The strip could start
   with the timer and let the microphone button carry the state.

## Checked and left as designed

- The idle Capture button is full terracotta with nothing to send; pressing it puts the cursor in
  the field. An earlier render dimmed it, which read as disabled, so that was removed.
- The accent outline on the field is the keyboard focus ring.
- Attachment chips are hairline controls on the draft, not badges on a card.

## Fixed during this review

- Cards showed around the edges of the bar and dock. Both now sit on a solid canvas band.
- The dock hint wrapped to two lines; it now reads "Write a memory" on the phone.
- The Capture button was dimmed while empty. It is no longer.

## Couldn't see

- Motion: the breathing of the Divining line and the cross-fade into the recording strip. A still
  frame shows neither duration nor easing. The Divining line holds still under reduced motion (tested).
- The software keyboard on a real device. The dock rising above it is covered by a widget test
  with simulated insets, not by a screenshot.
- Browser paste and drag-and-drop. The app builds for the web and passes the WASM dry run with the DOM listeners in it, but they were not exercised in a browser.
