---
inclusion: fileMatch
fileMatchPattern: ["app/lib/**", "docs/mockups/**"]
---

# Mobile-First Responsive Rules

Design and build the compact layout first, then expand. A desktop screen must never
look like a stretched phone. The reference screens are `docs/design-reference/`
(`mobile-stream.png` at 390 dp, `desktop-stream.png` at 1440 dp); the look is in
`design-system.md`.

## Breakpoints (`app/lib/app/breakpoints.dart`)

| Class | Width | Navigation | Stream | Capture | Detail |
|---|---|---|---|---|---|
| **compact** | < 600 | Translucent bottom bar: Stream, Grimoire, Astral Sea, Dossiers | 1 column, 16 dp gap | Inline capture card at the end of the stream (44 dp input, full-width Capture) | Full-screen route |
| **medium** | 600-1023 | 72 dp icon rail with a 2 dp terracotta indicator | 2 columns, 20 dp gap | Capture button in the top bar and the inline capture bar | Draggable bottom sheet |
| **expanded** | 1024-1439 | 232 dp sidebar | 2 columns, 20 dp gap | Compact Capture button in the top bar and a horizontal quick-capture bar | 420 dp right drawer |
| **large** | >= 1440 | 232 dp sidebar | 2 columns, 20 dp gap, content centered | Same as expanded | 480 dp right drawer |

Demo and judging resolutions (NFR-05): **1280x720** and **1440x900** must look
flawless, and **390x844** for mobile. Verify all three on every UI task.

## Mobile (390 dp) anatomy, top to bottom

1. **Top bar:** left, the 28 dp terracotta circular Vesper mark (feather) and the serif
   wordmark; right, two 32 dp outline icon buttons (Search, Settings). Search expands
   into a collapsible 40 dp search bar below the bar.
2. **Hero:** serif heading (36 dp, tight leading) and one muted line beneath it.
3. **Tabs:** a 3-segment muted pill: `Today`, `All memories`, `Pinned`.
4. **Stream:** vertical, 16 dp gap. Each card is 20 dp padded, `rounded-xl`, hairline
   border. It shows only a serif title, a two or three line excerpt, an optional
   warm-stone vertical-bar waveform, and the quiet timestamp.
5. **Inline capture card:** serif "A thought worth keeping", a 44 dp text input
   ("Write a memory in a sentence"), a full-width terracotta **Capture** button, and
   the lock-keyhole line "Saved privately on this device".
6. **Bottom nav:** four destinations, 20 dp Lucide icons with 12 dp labels;
   terracotta text only on the active one.

## Desktop (1440 dp) anatomy, three panes

- **Left, 232 dp sidebar:** Vesper lockup (mark and wordmark); nav items (Stream,
  Grimoire, Astral Sea, Dossiers, Settings) with a **2 dp terracotta left indicator**
  and an `elevated` background on the selected item; a hairline divider; a `Recent`
  list of titles; at the bottom "Private space" and "Only you can see this" with the
  lock-keyhole icon.
- **Center, flexible:** a 40 dp search bar with a `Ctrl K` badge (`⌘ K` on macOS) and a
  compact terracotta Capture button; the time-of-day greeting as the hero (no fake
  user names) and one muted line; hairline-bottom tabs with a 2 dp terracotta
  underline on the active one; a **2-column grid with a 20 dp gap**, 24 dp card padding
  and a subtle hover step toward `elevated`; a horizontal quick-capture bar at the end.
- **Right, 420 dp (large: 480 dp) detail drawer:** 28 dp padding; quiet timestamp, 24 dp serif title,
  a divider, the full body (16 dp, `textStrong`), an outline `Edit` button, and at the
  bottom a **Pin** row, "Keep this close to the surface", with a terracotta switch.
  (Pin replaces the reference's Archive: nothing is archived away, GR-03.)

## Input modes

- **Touch:** 48 dp hit areas (visual controls may be 32 dp), hold-to-record with
  haptics (`HapticFeedback.mediumImpact` on press, `lightImpact` on release and send),
  swipe a card for Pin and Snooze, pull-to-refresh disabled (the vault is local).
- **Pointer:** the hover lantern, hover step on cards, right-click context menus.
- **Keyboard:** `Ctrl/Cmd + K` opens the Summon palette, `/` focuses search, `N` focuses
  capture, `Enter` sends, `Esc` closes the drawer, arrow keys move between cards,
  `G` then `S/T/A/D` jumps between sections. Every action has a visible 2 dp
  terracotta focus ring.

Detect capabilities, not platforms: decide on hover and pointer behavior from the
pointer device kind and `MediaQuery`, not `kIsWeb`.

## Layout rules

- Build with `LayoutBuilder` and the breakpoint enum. No hardcoded `MediaQuery.size`
  checks scattered in widgets.
- Respect safe areas and the keyboard inset. The inline capture card scrolls into view
  above the keyboard.
- Text never scales below the type ramp. Support system text scaling up to 1.3x without
  clipping.
- Long content (transcripts, comparison tables) scrolls horizontally inside the card
  on compact layouts rather than shrinking the font.
