---
inclusion: fileMatch
fileMatchPattern: ["app/**", "docs/mockups/**", "docs/design-reference/**"]
---

# Design System: the midnight archival desk

Source of truth: the two reference screens in `docs/design-reference/`
(`desktop-stream.png`, `mobile-stream.png`) and this document. When they disagree
with SRS §5.1-5.3 (the "Victorian Séance Desk meets Linear" look, its color tokens
and fonts), **this document wins**. The SRS still owns what each haunting mechanic
*does* (REQ-SPK-01..06); this document owns how it *looks*.

Quiet, warm, tactile, content-first, deliberately restrained. A memory is a
sentence you chose to keep, and the interface gets out of its way.

## Never (each rule is enforced by `app/test/theme/design_rules_test.dart`)

- No glows, drop shadows, gradients (except the lantern and mist inside `lib/fx/`),
  neon, or colored card outlines. Cards have a hairline border and nothing else.
- No emojis. No filled or Material icons.
- No middot (`·`) chains. No all-caps tracked eyebrow labels. No monospace text.
- No second accent hue. Teal, amber and crimson are retired.
- No clutter: a card shows a serif title, an excerpt, an optional waveform and a
  quiet timestamp. Actions live in the detail drawer or on hover and focus, never as a
  row of pills on every card.

## Color: `VesperPalette` in vesper_core (single source), wrapped by `app/lib/theme/`

| Token | Hex | oklch | Use |
|---|---|---|---|
| `canvas` | `#0B0A09` | `0.11 0.012 55` | App background (plus 2% procedural grain) |
| `surface` | `#141210` | `0.15 0.014 55` | Cards, panels, the drawer |
| `elevated` | `#1C1917` | warm, one step up | Popovers, hover, selected sidebar item |
| `hairline` | `#F4EEE4` at 7% | `0.96 0.018 80 / 7%` | Every border and input outline |
| `textPrimary` | `#EFEAE2` | `0.93 0.018 80` | Titles, primary text (warm alabaster) |
| `textStrong` | `#DFD8CE` | `0.87 0.018 78` | Body copy in the drawer |
| `textSecondary` | `#9C948A` | `0.68 0.022 72` | Excerpts, timestamps, captions (muted stone) |
| `accent` | `#C45D4D` | `0.55 0.14 32` | **The one accent hue**: wax-seal terracotta (icons and rules) |
| `accentText` | `#D46A5A` | lighter terracotta | Small terracotta *text* (>= 4.5:1) |
| `accentFill` | `#B4503F` | deeper terracotta | Fill of the primary Capture button |
| `onAccentFill` | `#FFFFFF` | white | Label and icon on an `accentFill` (5.05:1) |
| `mist` | `#8F877B` | warm stone | Mist veil, waveform bars, quiet dots |

`accent` is used for: the active nav indicator (2 dp left bar on desktop, active label
on mobile), the active tab underline, focus rings, switches, and the 28 dp circular
Vesper brand mark. The primary Capture button uses the deeper `accentFill` with a white
label. Nothing else is terracotta.

### Measured contrast (WCAG 2.x, same math as the PBT suites)

| Text | on canvas | on surface | on elevated |
|---|---|---|---|
| `textPrimary` | 16.52 | 15.61 | 14.60 |
| `textStrong` | 13.99 | 13.22 | 12.37 |
| `textSecondary` | 6.61 | 6.24 | 5.84 |
| `accentText` | 5.66 | 5.35 | 5.00 |
| raw `accent` as text | 4.73 | **4.47 ✗** | **4.18 ✗** |

Raw `accent` is for rules and icons only, which is why `accentText` exists.

**Capture button (decided Nov 23).** White on the raw `#C45D4D` measures 4.19:1, below
AA (GR-05). The fill is therefore the slightly deeper `accentFill` `#B4503F`, with a crisp
white label at **5.05:1**. This keeps the reference's light-label look while passing AA.

## Decay and contrast (approved GR-05 resolution, unchanged by the retheme)

Text alpha is `max(prominence, roleFloor)` with floors `primary 0.55` (`textPrimary`,
`textStrong`), `secondary 0.85` (`textSecondary`) and `accent 1.0` (`accentText` never
fades). The mist veil under text is capped at 4% opacity (denser mist only in margins
and corners, which hold no text). Worst rendered contrast on the card surface is
**4.63:1**. A decayed card only ever renders on `surface`; anything that lifts a card to
`elevated` (hover, focus, drawer, search hit) also restores 100% prominence.

## Typography (bundled, SIL OFL, never fetched at runtime)

| Role | Face | Size / leading |
|---|---|---|
| Hero heading (screen title, greeting) | Source Serif 4 medium (500) | 36, tight (1.12), tracking -0.4 |
| Wordmark | Source Serif 4 regular | 20 / 28 |
| Card title | Source Serif 4 medium (500) | 20 / 1.3 |
| Detail drawer title | Source Serif 4 medium (500) | 24 / 32 |
| Detail body | Inter 400 | 16 / 1.7, `textStrong` |
| Excerpt, descriptions | Inter 400 | 14 / 1.65, `textSecondary` |
| Controls, nav, tabs, buttons | Inter 500 (600 for the active tab and Capture) | 14 / 20 |
| Timestamps | Inter 400 with `FontFeature.tabularFigures()` | 12 / 16, `textSecondary` |

Newsreader and JetBrains Mono are removed. There is no monospace text anywhere.

## Iconography

`lucide_icons_flutter` (MIT, wrapping ISC Lucide), **weight 300 set = 1.5 px stroke
outline**, 16 or 20 dp, always via `app/lib/theme/vesper_icons.dart`. Approved glyphs:
`feather` (brand and Capture), `search`, `settings`, `library` (Stream), `sun` (Today),
`calendarDays` (Grimoire), `layers` (Astral Sea), `bookOpen` (Dossiers),
`lockKeyhole` (private), `fileText` (note), `micVocal` (voice), `audioLines`,
`pencil` (Edit), `pin` (Pin). **There is no archive.** Nothing is ever archived away
(GR-03); pinning keeps a memory crisp and the mist handles the rest.

## Shape and spacing

4 dp grid. Cards: `rounded-xl` (12), 1 dp hairline, **20 dp padding on mobile with a
16 dp gap, 24 dp padding on desktop with a 20 dp gap**. Controls radius 8. Search bar
and text input 48 dp tall (the smallest touch target, spec 06 task 4.2), icon buttons 32 dp visual with a 48 dp hit area.
Desktop hover: the card moves one surface step toward `elevated` (no shadow).

## Layout (full spec in `responsive.md`)

Mobile (390): top bar, serif hero, three tabs, one-column stream, inline capture card,
translucent bottom nav. Desktop (1440): 232 dp sidebar, flexible center, 480 dp detail
drawer (420 dp from 1024 to 1439). Tabs are `Today`, `All memories`, `Pinned`. Navigation is `Stream`, `Grimoire`,
`Astral Sea`, `Dossiers` (plus `Settings`).

## Copy

Sentence case, plain and warm. No fake user names (Vesper has no accounts): the
greeting is time of day only ("Good evening."). Metadata is natural prose in the
quiet timestamp ("Today, 8:12 PM", "Yesterday, 6:18 PM", "Monday, 9:06 AM"). The
location and weather stamp (REQ-CAP-04) is a plain sentence in the drawer under the
timestamp ("In Santo Domingo, 27 degrees and raining"), not a stamped label on cards.
Privacy line: "Saved privately on this device".

## The six functional mechanics, restrained (REQ-SPK)

The effects keep their jobs and lose their color. All of them live in margins,
backgrounds and transitions, never over text (GR-05), and all use only the palette.

1. **Mists of Forgetfulness** (decay, spec 01). `Decay.prominence` as before. Veil is
   `mist` at up to 4% behind text; corner frost is two or three 1 dp `mist` strokes at
   under 16% alpha in the top-left and bottom-right corners. **Lantern:** a faint
   alabaster light (`textPrimary` at 6%, radius 160) follows the pointer and clears
   the mist under it. Hover, focus and search hits restore 100% regardless. On touch,
   the card nearest the vertical center (reading band) or a long press acts as the
   lantern.
2. **Séance Planchette and Astral Threads** (search). The planchette is a thin
   `textSecondary` ring (1.5 dp) with a small terracotta dot when it locks on, gliding
   between results. Threads are 1 dp curves in `mist` at 40%, and terracotta only for
   threads that connect cited answers.
3. **Cursed Embers and Ash Dissolve** (urgency). **No border and no outer glow.** A
   quiet terracotta wash rises from the card's bottom edge *inside* the card (alpha
   0.04 to 0.10, breathing every 6 s calm, every 2.4 s urgent), and the countdown is
   `accentText`. Urgency is carried by rhythm and intensity, not hue. The Ash Dissolve
   erodes the card from its bottom edge up along one smooth wave: a 1 to 2 dp terracotta
   hairline (pulled toward the ash) on the receding edge only, a soft fringe of charred
   stone `ash` (`#6E6862`) behind it, and a light dusting of tiny stone slivers and a few
   terracotta sparks born on that edge. No fire, no glow, no confetti over the whole card.
4. **Phantom Double-Exposure** (contradiction). A small corner badge drawn twice with a
   2 dp offset in `mist` (a doubled outline, no chroma). On hover or tap the earlier
   card drifts in beside the current one as an `elevated` ghost with a hairline,
   quoting both spans, with Dismiss and "I changed my mind".
5. **EVP waveforms** (voice). Rounded vertical bars in `mist` (2 dp wide, 3 dp gap);
   the played part is `textPrimary`. Brain Dump fracture lines are 1 dp terracotta
   vertical rules (an active indicator). Tapping a segment seeks to it.
6. **The Astral Sea** (map). A dark field of `textSecondary` stars of varied size,
   hairline constellation lines, People Dossiers as terracotta wax-seal circles with a
   serif initial, and the Serendipity bottle as a small card with a feather mark.

## Motion

| Kind | Duration | Curve |
|---|---|---|
| Micro (hover, tab) | 120 ms | `easeOutCubic` |
| Standard (drawer, route) | 240 ms | `easeInOutCubicEmphasized` |
| Planchette glide | 420 ms per hop | spring (damping 0.8) |
| Ash dissolve | 1 200 ms | particles rising |
| Ember breathing | 6 s calm, 2.4 s urgent | sine, inside the card |

**Reduced motion (REQ-POL-03):** honor `MediaQuery.disableAnimations` and the in-app
toggle with a static equivalent for each effect (static mist tint, static ember wash,
planchette in place, ash as a 200 ms fade). Functional state is never lost.

## Shaders and performance (approved: lightweight shaders with fallbacks)

Small fragment shaders and `CustomPainter` only, each with a fallback. One shared
ambient ticker pauses when hidden; animated layers sit in `RepaintBoundary`; particle
pools are preallocated; `MistVeil` shares **one cached `FragmentShader`** across cards
(uniforms are set per paint pass in a single painter) rather than one per card.
Budget: >= 55 FPS (NFR-03).

## Procedural sound (REQ-POL-01)

Soft parchment whisper (filtered noise), a low chime (two detuned sines) and a sparse
ember crackle, synthesized at runtime, **muted by default** with a persistent toggle.
