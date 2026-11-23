---
inclusion: fileMatch
fileMatchPattern: "app/lib/**"
---

# Mobile-First Responsive Rules

Design and build the compact layout first, then expand. A desktop screen must never
look like a stretched phone.

## Breakpoints (`app/lib/app/breakpoints.dart`)

| Class | Width | Navigation | Stream | Capture | Detail |
|---|---|---|---|---|---|
| **compact** | < 600 | Bottom nav (Stream, Grimoire, Astral Sea, Dossiers) | 1 column | Bottom capture dock, thumb zone, hold-to-record mic | Full-screen route |
| **medium** | 600–1023 | Navigation rail | 2-column grid | Composer docked at the bottom of the stream | Bottom sheet / half drawer |
| **expanded** | 1024–1439 | Extended rail with labels | 3-column masonry | Composer at the top of the stream | Right-side inspection drawer (420 dp) |
| **large** | ≥ 1440 | Extended rail | 3–4 columns | Composer at the top | Persistent right panel for answers, Grimoire peek and the drawer |

Demo and judging resolutions (NFR-05): **1280×720** and **1440×900** must look
flawless. Verify both on every UI task.

## Input modes

- **Touch:** 48 dp targets, hold-to-record with haptics (`HapticFeedback.mediumImpact`
  on press, `lightImpact` on release and send, `heavyImpact` on ash dissolve), swipe a
  card for quick actions (pin / done / snooze), and pull-to-refresh disabled (the
  vault is local).
- **Pointer:** hover lantern, hover reveal of the phantom card, cursor changes, and
  right-click context menus.
- **Keyboard:** `Ctrl/Cmd + K` opens the Summon palette, `/` focuses search, `N` focuses
  capture, `Enter` sends, `Esc` closes drawers, arrow keys move between cards, and
  `G` then `S/T/A/D` jumps between sections. Every action has a visible focus ring
  (`candleAmber` 2 dp).

Detect capabilities, not platforms: decide on hover and pointer behavior from the
pointer device kind and `MediaQuery`, not `kIsWeb`.

## Layout rules

- Build with `LayoutBuilder` and the breakpoint enum. No hardcoded `MediaQuery.size`
  checks scattered in widgets.
- Respect safe areas and the keyboard inset. The capture dock rises above the keyboard.
- Text never scales below the type ramp. Support system text scaling up to 1.3× without
  clipping.
- Long content (transcripts, comparison tables) scrolls horizontally inside the card
  on compact layouts rather than shrinking the font.
