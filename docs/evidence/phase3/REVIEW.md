# Phase 3 design critique: Smart Expiry, Cursed Embers, Pin and triage

Heuristic evaluation of the evidence in this folder (spec 03, Tasks 5 to 8). Expert review of
rendered frames from the real app, not user research and not an accessibility certification.

**Brief.** Someone who keeps notes and wants the vault to tidy itself: temporary notes (a
parking spot, a Wi-Fi password) should fade without risking real ones, and triage should take
seconds with a thumb or a keyboard. Dark "midnight archival desk" design system: calm cards, one
terracotta accent, no glows, no chip rows on a resting card. Platforms: 1280x720 desktop with a
mouse and keys, 390x844 phone with touch. Draft quality, release candidate for the hackathon.

## What was seen

| File | What it shows |
|---|---|
| `lanes-1280x720.png` | All memories: the Expiring lane (two cards, soonest first, one with a live countdown) and the start of the Pinned lane |
| `card-hover-1280x720.png`, `card-menu-1280x720.png` | A hovered card with its menu button, and the menu open: Pin, then `2h`, `24h`, `7d`, `Never` |
| `ember-breathing-1280x720.gif`, `.png` | 24 frames, six seconds: one calm breath (6 s) and two and a half urgent ones (2.4 s) |
| `ember-reduced-motion-1280x720.png`, `-later-` | Reduced motion: the same wash, identical three seconds later |
| `ash_dissolve.gif`, `ash-dissolve-mid-1280x720.png`, `ash-dissolve-after-*.png` | 1,200 ms of ash on the parking note (rendered and played at 25 fps, 40 ms per frame, one shared palette with a fixed ordered dither so the dark gradients do not band or shimmer), the frame at 600 ms, and the stream after |
| `ash-dissolve-reduced-motion-1280x720.gif` | The 200 ms fade |
| `phone-stream-390x844.png`, `phone-swipe-pin-390x844.png`, `phone-swipe-tray-390x844.png` | Phone: the stream, a card held past the pin threshold, and a card pulled onto the tray |

**Not evaluated** (the frames cannot show it): the keyboard focus ring and focus order,
screen-reader output (the swipe actions are exposed as custom actions and tested, not heard), the
crackle sound and the haptic ticks (hooks are tested, the sound is spec 06), and whether 30 fps
ember repaint and the 132-particle ash pool hold 55 FPS on a GPU laptop (same open item as 8.6 of
spec 01: headless software rendering only).

## Findings

Severity is NN/g 0 to 4. There are no 3 or 4.

**Visual and hierarchy**

1. **Cursed Embers stay restrained (positive, 0).** The urgent card has a warm wash rising from
   the bottom inside the hairline, no coloured border, no halo, and the headline and preview keep
   their contrast. The 3-day card is nearly indistinguishable from a plain card, which is the
   intent (4% alpha). Urgency reads through the terracotta countdown text first, the wash second.
2. **The lane headers are quiet and scannable (positive, 0).** "Expiring" in terracotta,
   "Pinned" in alabaster, a chevron and a count in muted caption. Sentence case, no badge.
3. **Card menu opened over the card's own headline (2, fixed).** The first render hung the menu
   from the 28 dp button and covered the end of the title. It now opens just under the button
   (`menuPositionFor(below: true)`); `card-menu-1280x720.png` is the fixed version.
4. **A swiped card leaked outside its own edge (2, fixed).** The first phone frames showed the
   displaced card over the page margin. It is now clipped to its own rounded rectangle only while
   displaced (nothing is clipped at rest), so it slides under its own edge.
5. **On the open tray, a fragment of the card ("ook") stays at the left edge (1, open).** It is the
   honest cue that the card is still there and a tap closes it, but a half word reads a little
   clumsily. Candidate: fade the displaced card's text toward its edge. Left as is.

**Usability and interaction**

6. **Triage lives where the hand already is (positive, 0).** Resting cards carry one quiet line.
   The pin, the expiry control and the menu appear on hover or focus; on touch the same actions
   are a swipe away. Nothing in the resting stream looks like a toolbar.
7. **`Done` and `Snooze` are dimmed on a card with no task (1).** The tray still shows all three
   actions, as the spec lists them, and the two that cannot act are visibly inert. The alternative
   is to hide them. Kept as specified; a decision for you.
8. **Swipe right pins at 88 dp, with the pin and its word lit at the threshold (positive, 0).**
   The pin hint says "Pin" or "Unpin" in terracotta only once releasing would act, and one
   `selectionClick` marks the crossing. The rest state is calm grey, so the card never looks
   armed when it is not.
9. **The countdown is live only when it matters (positive, 0).** Above an hour it reads "Expires
   in 3 days" and refreshes with the app clock; under an hour it is `mm:ss` and ticks once a
   second; at zero it stays `00:00`, never negative.

**Accessibility** (estimated from frames, no DOM)

10. **Terracotta text on the card surface (0).** The countdown, lane label and `Pin` hint use
    `accentText`, which the contrast properties already pin at 4.5:1 or better on every surface.
11. **Dimmed tray actions are below 3:1 (1, by design).** Disabled controls are exempt from the
    contrast rule and are not the only cue (the control also does nothing and is announced as
    disabled). Noted rather than changed.
12. **Reduced motion keeps every state (positive, 0).** The ember wash is static at its steady
    alpha, the dissolve is a 200 ms fade with no particles, and the swipe settles without a
    spring.

**Ash Dissolve, second pass (after the first GIF read as blocky and off-brand)**

The first version scattered 220 confetti dots on a grid over the whole card and cut the card
away with a thresholded noise mask, which left hard binary holes. Both read as a screensaver,
not as an archive. It was redesigned (`ash.frag`, `ash_dissolve.dart`, `ash_particles.dart`).

- **A single wave, bottom up (positive, 0).** The card is eaten from its bottom edge to its top
  by one smooth front, bent by four octaves of value noise (about 16 dp of sway, flat where it
  enters and leaves the card). It continues the direction of the ember wash. There are no
  islands or pinholes, because the edge is a height field and not a threshold of 2D noise.
- **The edge is a hairline, not fire (positive, 0).** Along the front only: a 1 to 2 dp
  terracotta line pulled 35% toward the ash, uneven and never fully opaque; the paper darkens
  a few dp ahead of it, and a soft grainy fringe of charred stone (`#6E6862`) trails behind and
  fades to transparent within 8 dp. No bright orange, no outer glow, no blur. A test caps every
  pixel at the accent's own saturation and the hairline at 3 px per column.
- **Ash only where the card is burning (positive, 0).** 132 particles are born on the front at the
  moment it passes, not before: about 85% stone and charcoal slivers (1 to 2.5 dp, alpha 0.25 to
  0.65) that rise on an eased curve with a slow curl and fade out, and about 15% terracotta
  sparks (1 to 1.5 dp) that cool to stone within 250 ms. At 1280x720 they are faint on purpose:
  a dusting trailing the edge, visible in the GIF as grain in the dark below it.
- **The stream settles (positive, 0).** The card's slot closes on an eased curve while the front
  is in the upper half of the card, and never faster than the front has cleared it, so the cards
  below rise into space that is already empty and nothing snaps when the card is deleted.
  Reduced motion keeps the 200 ms fade and does not move anything.
- **The fallback matches (positive, 0).** With no shader or no snapshot, the same wavy front
  wipes the snapshot (or a flat card) with a feathered mask drawn with canvas calls, and the
  same slivers ride it.
- **Open (1): the slivers are very small.** At the specified 1 to 2.5 dp and 0.25 to 0.65 alpha
  they are subtle on a 1280x720 capture and nearly invisible in a downscaled thumbnail. That is
  the delicate look that was asked for; if it reads as too quiet in a demo, raising the alpha
  range to 0.4 to 0.8 is a one-line change in `ash_particles.dart`.

**Content**

13. **Plain words (positive, 0).** "Expires in 08:00", "Expires in 3 days", "Pin", "Done",
    "Snooze", "Expire". No jargon, no all caps, no emoji, no middots.

## Verdict

0 major, 2 minor findings fixed during the review, 2 cosmetic notes open (5 and 11), and one
decision for you (7). The ember and the ash read as the design system asks: terracotta only, flat,
no glow, and the phone triage is discoverable because the card itself shows what releasing will do.
