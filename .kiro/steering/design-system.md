---
inclusion: fileMatch
fileMatchPattern: "app/**"
---

# Costume Contest Design System (SRS §5)

North star: **Linear meets a Victorian Séance Desk.** Smoked glass, obsidian stone,
aged index stock, brass instruments, faint bioluminescent ink. No pumpkins, no
dripping fonts, no neon orange-and-purple clutter.

## Color tokens — values live in `vesper_core` (`lib/src/design/tokens.dart`); `app/lib/theme/` is the only app code that turns them into `Color`s

| Token | Value | Use |
|---|---|---|
| `canvas` | `#0A0B0E` + 2% procedural noise | App background |
| `surface` | `#13151C` + backdrop blur 12 | Cards, panels, drawers |
| `elevated` | `#1B1E28` | Hover, command palette, popovers |
| `hairline` | `rgba(255,255,255,0.08)` | Borders and dividers |
| `parchment` | `#EDE9E0` | Headlines, primary body text |
| `silverAsh` | `#9A98A6` | Previews, metadata, captions |
| `astralTeal` | `#2DD4BF` | AI connections, threads, EVP, planchette lock |
| `candleAmber` | `#F59E0B` | Lantern, upcoming deadlines, pinned highlights |
| `cursedCrimson` | `#EF4444` | Expiry < 2 h, overdue, contradiction glitches |

Measured contrast (WCAG 2.x):

| Text | on canvas | on surface | on elevated |
|---|---|---|---|
| parchment | 16.24 | 15.05 | 13.72 |
| silverAsh | 6.95 | 6.44 | 5.87 |
| astralTeal | 10.57 | 9.80 | 8.93 |
| candleAmber | 9.16 | 8.49 | 7.74 |
| cursedCrimson | 5.23 | 4.85 | **4.42 ✗** |

Crimson **text** on `elevated` fails AA. On elevated surfaces, use crimson only for
borders, icons and large text (≥ 3:1), or use the `crimsonText` variant `#F87171` for
small text. Never use the hex values above directly in widgets; the
`design-token-guard` hook flags `Color(0x…)` literals outside `lib/theme/`.

## Typography (all SIL OFL, bundled)

| Role | Family | Mobile | Desktop |
|---|---|---|---|
| Card headline | Newsreader 600 | 18/24 | 20/26 |
| Section title | Newsreader 500 | 24/30 | 30/36 |
| Body / preview | Inter 400 | 15/22 | 15/22 |
| UI label / chip | Inter 500 | 13/18 | 13/18 |
| Metadata stamp | JetBrains Mono 400, uppercase, +0.04em | 11/16 | 12/16 |

Example metadata stamp: `SANTO DOMINGO · 27°C · RAIN · TUE 21:14`.

## Shape, spacing and elevation

- 4 pt spacing grid. Card padding 16 (mobile) / 20 (desktop).
- Index cards: radius 10, `hairline` border, faint ruled-line texture in the header
  band. No drop shadows. Depth comes from blur, border and glow.
- Modality badges (`VOICE`, `IMAGE`, `LINK`, `TEXT`, `COMBO`, `TABLE`) are mono, 10 pt,
  outlined in `hairline`, with an accent dot.
- Minimum touch target 48×48 on mobile.

## Motion

| Kind | Duration | Curve |
|---|---|---|
| Micro (chips, hover) | 120 ms | `easeOutCubic` |
| Standard (drawer, route) | 220–280 ms | `easeInOutCubicEmphasized` |
| Planchette glide | 420 ms per hop | spring (damping 0.8) |
| Ash dissolve | 1 200 ms | particles with gravity reversed |
| Ember breathing | period 4 s (calm) → 1.2 s (urgent) | sine |

**Reduced motion (REQ-POL-03):** honor `MediaQuery.disableAnimations` (which reflects
`prefers-reduced-motion` on web) and the in-app toggle. Replace motion with an
equivalent static state: a static mist tint, a static ember border color, the
planchette appearing in place, and ash as a 200 ms fade. Functional state is never lost.

## The six functional spooky mechanics (REQ-SPK)

1. **Mists of Forgetfulness** — `prominence(daysSinceInteraction)` from `vesper_core`:
   `1.0` for 0–3 days, a continuous drop to `0.65` at day 4, then a linear fall to the
   `0.45` floor at day 14, and `0.45` after that. Pinned cards are always `1.0`.
   Prominence drives the mist veil opacity, frost/cobweb corner filaments, border
   alpha and thumbnail desaturation.
   **Approved resolution — text contrast floor:** text alpha is
   `max(prominence, roleFloor)` with `roleFloor = 0.55` for parchment, `0.85` for
   silverAsh and `1.0` for accent text (chips, deadlines, countdowns never dim). The
   mist veil under the text area is capped at 4% opacity (denser mist only in margins
   and corners). Measured worst case with veil: 4.61:1 (crimson accent). Text never
   drops below 4.5:1. PBT P2 enforces this against the real tokens in
   `vesper_core/lib/src/design/tokens.dart`, the single source of the palette values.
   **Decay only on `surface`:** a decayed card always renders on `surface`. Anything that
   lifts a card to `elevated` (hover, focus, drawer, search hit) also restores 100%
   prominence. PBT found silverAsh decaying on `elevated` drops to 4.39:1.
   **Lantern:** a warm `candleAmber` radial glow (~12% alpha, radius 160 dp) follows the
   pointer and burns the mist off under it. Hover, focus and search hits restore 100%.
   On touch devices, a long press or scrolling a card into the centered "reading band"
   acts as the lantern.
2. **Séance Planchette & Astral Threads** — a translucent brass-and-glass reticle glides
   across the results and locks onto the top matches (teal lock ring). Teal SVG-style
   Bézier threads connect cards that share links or citations in the answer.
3. **Cursed Embers & Ash Dissolve** — the ember border hue follows the time remaining:
   amber at ≥ 24 h, interpolating to crimson at 2 h, crimson below 2 h. Breathing speeds
   up as urgency rises. At expiry, the card dissolves into rising ash particles
   (pool ≤ 220 per card) on an overlay before unmounting.
4. **Phantom Double-Exposure** — a contradiction-flagged card shows a chromatic offset
   whisper on a corner badge only. Hovering or tapping it reveals the earlier card as a
   translucent ghost beside it, with Dismiss and Resolve actions.
5. **EVP Spirit-Box waveforms** — phosphor teal oscilloscope waveforms for every audio
   clip. Brain Dumps show glowing vertical rune fracture lines at topic splits. Tapping
   any segment seeks to its exact second.
6. **The Astral Sea** — a star-chart canvas: topic clusters as softly pulsing
   constellations, threads as faint teal lines, People Dossiers as wax-sealed portrait
   nodes, and the Serendipity pair drifting ashore as a glowing bottle card.

## Approved resolution — lightweight shaders with fallbacks

Effects use small GLSL fragment shaders (`FragmentProgram`, valid on Impeller and Flutter
web) and `CustomPainter`. No 3D scenes, no large textures, no heavy WebGL assets. Every
shader has a fallback (gradient or blur) used when it fails to compile or load.

## Performance budget (NFR-03: ≥ 55 FPS)

- One shared ambient ticker drives all ambient effects. It pauses when the tab is
  hidden or the app is backgrounded.
- Effects render only for visible cards (lazy slivers). Shader layers are capped at
  DPR 2.
- Particles come from preallocated pools. No allocation per frame in painters.
- Wrap animated layers in `RepaintBoundary` so the text doesn't repaint.

## Procedural sound (REQ-POL-01)

Parchment whisper (filtered noise burst), crystal chime (two detuned sines with a decay
envelope), ember crackle (sparse impulses through a band-pass). Synthesized at
runtime. **Muted by default.** A persistent mute toggle sits in the header, and audio
unlocks on the first user gesture.
