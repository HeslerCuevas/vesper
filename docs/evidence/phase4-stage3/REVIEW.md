# Spec 04 stage 3: design critique (tasks 9 to 11)

What was looked at: the stills and frames in this folder, rendered by
`app/test/evidence/phase4_stage3_test.dart` at 1280x720, 1440x900 and 390x844. Brief: a person
keeping and finding their own memories on a laptop or a phone, in a dark, quiet, archival design
system (`design-system.md`); this is a release candidate for a hackathon demo. Tasks: browse the
whole vault as a map and open a memory from it; meet a daily pairing; pick several memories and
compile them into notes.

**Overall read.** Solid, close to ship: the map reads as a night sky rather than a diagram, and the
pairing and Compile surfaces stay as quiet as the rest of the app. Two things on the phone needed
fixing and were fixed in this pass. 0 catastrophes, 0 major left, 1 minor, 2 cosmetic.

## What's working

- The Astral Sea keeps the system's restraint: stars in stone grey, constellations as soft
  discs with serif italic names, one terracotta element (the dossier seal) that the eye goes to
  first. Nothing glows or shouts.
- Search on the map does what a reader hopes for: matches get a terracotta ring and full
  brightness, everything else drops back, and only the matches are named.
- Compile's result sheet puts the document first and the sources under it. The `[n]` marks are in
  the accent text colour and every one is a button to the memory behind it.

## Fixed during this review

1. **The bottle sat behind the tab bar on phones (Major).** In the 390x844 map the Serendipity
   bottle came to rest at the bottom edge, under the translucent tab bar. It now rests 96 dp
   higher on compact layouts (`bottomInset`), and a test pins it.
2. **The bottle could not be reached except by a pointer (Major, accessibility).** It is painted,
   so it had no name, no focus and no keyboard action. A transparent, focusable target with the
   label "Today's Serendipity pairing" now sits over it, so Tab, Enter and a screen reader open the
   pairing.
3. **Matched titles competed with unmatched ones (Minor).** With a search on, every star near a
   match kept its title. Now only matches (and the open memory) are named.
4. **Search hits looked as faded as the rest (Minor).** A match that had rested for weeks was drawn
   at its resting brightness inside its ring. Matches now shine at full strength, as search hits do
   in the stream.

Not from the critique, but found while making these frames: the map was drawn from the grid
fallback, because a card read from the database does not carry its embedding. The layout now reads
the `embeddings` table, and a test checks that two themes end up in different constellations.

## What I'd still tighten

1. **The Compile bar covers the first picked card on a phone (Minor).** In `compile-bar-390x844`
   the bar wraps to two rows and sits over the card list, so the title of the first picked card is
   hidden behind it. One option: dock it where the capture surface is while a selection is open, or
   shorten "Executive Summary" to "Summary" on phones so the bar fits one row.
2. **The map ends in a hard edge under the search field (Cosmetic).** Stars and names are cut by a
   straight line at the top of the map area in `astral-search-1280x720` and
   `astral-preview-1440x900`. Consider letting the map run behind the header, or fading the top 24 dp.
3. **The preview card shares the bottom edge with the bottle and the zoom controls (Cosmetic).** On
   1440x900 they do not touch, but on a short window they would. Worth a look if the map ever gets a
   third floating element.

## Couldn't see

- **Motion.** The fly-to, the bottle's drift and bob and the constellation pulse exist as frame
  sequences (`*.gif`), which show that things move but not how it feels: easing, speed and the
  reduced-motion variant in motion were not judged. The reduced-motion still
  (`astral-sea-reduced-1280x720.png`) shows no pulse or drift state, as intended.
- **Keyboard focus on the bottle.** The focus ring of the new target is not in any frame.
- **A real 55 FPS.** See `PERF.md`: measured on a software rasterizer, and not reached there.
