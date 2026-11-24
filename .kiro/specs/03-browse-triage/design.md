# Design Document — 03 Browse & Triage

## Overview

> **Design reset (Nov 23, 2026).** The look follows `.kiro/steering/design-system.md` and
> the reference screens in `docs/design-reference/`: a card shows a serif title, an
> excerpt, an optional waveform and a quiet timestamp. The badges, mono stamps and chip
> rows sketched below are replaced by that anatomy; actions live in the detail drawer
> and on hover and focus. One terracotta accent, no glows or colored outlines.

```
CaptureStream
 ├─ ExpiringLane (sorted by expiresAt)      ← expiringCardsProvider
 ├─ PinnedLane (collapsible)                ← pinnedCardsProvider
 └─ StreamGrid (lazy slivers, 1–4 columns)  ← streamCardsProvider (createdAt desc)
      IndexCard
       ├─ MistVeil / LanternLayer (spec 01)
       ├─ EmberBorder        ← urgencyProvider(cardId)  (vesper_core.urgency)
       ├─ Header: headline, badges, pin mark, retry icon
       ├─ Body: preview | TablePreview | Thumbnail | MiniEvp
       ├─ ContextStampLine
       └─ ActionChips        → ActionItemReducer (spec 05)
InspectionView (drawer | sheet | route by breakpoint)
 ├─ RawSection (text, image viewer, link archive, download original)
 ├─ EvpPlayer + TranscriptList (seek, highlight)
 ├─ DerivedSection (OCR, palette, table, tags/headline inline edit)
 └─ Connections / Contradictions / Dossiers (slots for spec 04)
ExpirySweeper (app service) → AshDissolveOverlay → CardRepository.deleteExpiredCard
```

## Components

### IndexCard

- A `StatelessWidget` driven by a `CardViewModel` (selected from Riverpod with `select`
  so a single card rebuilds alone).
- Height rhythm: preview clamped to 2 lines; tables show at most 3 rows; thumbnail aspect
  is 16:10 on compact and 4:3 in the grid. Masonry on expanded/large is allowed to vary,
  but each card type has a fixed max.
- `MiniEvp`: 48 dp tall painter from `peaks` (Float32List of about 400 values), with a
  play/pause control and progress overlay. It shares the `AudioPlayerService` singleton,
  so only one clip plays at a time.

### Urgency (`vesper_core/src/urgency/urgency.dart`)

```dart
Urgency urgencyFor({DateTime? expiresAt, DateTime? nextDue, required DateTime now});
// remaining = min(expiresAt, nextDue) - now
// level u ∈ [0,1]: 0 if remaining ≥ 24h, 1 if remaining ≤ 2h (incl. overdue), smoothstep between
// wash alpha: lerp(0.04, 0.10, u)   period: lerp(6.0s, 2.4s, u)   active: remaining ≤ 72h (due) or expiry set
```

The function is pure and covered by a property: `u` is non-decreasing as `now`
increases, stays in [0, 1], and equals 1 under 2 hours.

### EmberWash (replaces the first design's EmberBorder)

Restrained per `design-system.md`: no border, no outer halo, no `MaskFilter`. A
`CustomPainter` fills a vertical gradient from the card's bottom edge upward *inside* the
card in terracotta (`accent`), alpha `lerp(0.04, 0.10, u)` modulated by
`0.5 + 0.5·sin(2πt/period)` with `period = lerp(6 s, 2.4 s, u)`. It is the only gradient
besides mist and the lantern, so it lives in `lib/fx/`. It reads `AmbientClock` and
repaints inside its own `RepaintBoundary`. Under reduced motion it draws the static
alpha at `u`. Hue never changes: urgency is intensity and rhythm.

### ExpirySweeper (app-level service)

- On start and resume it queries `expires_at <= now` and dissolves each card. It then
  schedules a `Timer` for the next soonest `expiresAt` (capped at 1 hour, then re-query).
- For each due card it asks `ExpiryPolicy.dueForDissolve(card, now)` (from `vesper_core`)
  and then calls `repo.deleteExpiredCard(id, now)`, the only deletion path.
- If the card is on screen, it emits `AshEvent(cardId, rect, snapshot)` first. The
  overlay plays the animation, and the deletion runs on animation end or after 1.5 s at
  most, so deletion is never lost if the frame is dropped.
- Idempotent: a missing card is a no-op, and a second sweep can't delete twice.

### AshDissolveOverlay

- An `Overlay` entry above the stream. The card is captured with
  `RenderRepaintBoundary.toImage(pixelRatio: min(dpr, 1.5))`.
- A particle pool of 220 per event (preallocated `Float32List` for x, y, vx, vy, life
  and size). Particles spawn on a jittered grid over the card rect, sample their color
  from the snapshot, then rise with negative gravity, curl noise drift and fade, while
  the card image erodes with a threshold-noise mask (a small `ash.frag` shader, or a
  fallback of a fading image plus particles only). The animation lasts 1,200 ms.
- Reduced motion: a 200 ms fade and collapse, no particles.

### Expiry UI

- `ExpiringLane` sits at the top of the stream when non-empty. Each card shows a
  countdown chip from `vesper_core.formatCountdown` (`2d 4h`, `3h 12m`, `09:41`).
- Presets dispatch `setExpiry(cardId, now + preset)` or `clearExpiry`. These are the
  only writers of `expiresAt` besides digestion (Scribe / Chronomancer proposals).

### InspectionView

- Responsive container: `expanded/large` uses a right drawer of 420 dp (large: a 480 dp
  persistent panel); `medium` uses a `DraggableScrollableSheet`; `compact` pushes
  `/card/:id`.
- Image viewer: `InteractiveViewer` over the original bytes from `MediaStore`, with
  pinch and scroll zoom. "Download original" saves the file on mobile and triggers a
  blob download on web.
- Link archive: snapshot text rendered as sanitized Markdown (an allowlist of headings,
  lists, emphasis and links; links open in a new tab with `noopener`).
- Inline edit: tapping the headline turns it into a `TextField`; tags are editable
  chips. Edits set `userEdited.headline` / `userEdited.tags`, which `DigestApplier`
  respects.

### EVP player

- `AudioPlayerService` wraps `just_audio`. Sources are a mobile file path or a web blob
  URL. It supports `ClippingAudioSource` for Brain Dump child slices.
- `EvpPainter` draws the peaks as rounded vertical bars (2 dp wide, 3 dp gap, warm
  `mist`; the played part in `textPrimary`), the progress head, and fracture lines (a
  1 dp terracotta vertical rule) for each boundary. No glow, no blur. Segment labels are
  positioned with collision avoidance.
- `openAt(cardId, seconds)` opens the inspection view and seeks once the source is ready.
- Peaks are computed at digestion time on the client (PCM decode on mobile; on web the
  `AudioContext.decodeAudioData` envelope) and stored on the card, so they're never
  recomputed per frame.

## Swipe and keyboard triage

- `Dismissible`-style custom gesture (no removal): right pins, left reveals a three-button
  tray. Haptic `selectionClick` at thresholds.
- `CardFocusTraversal` with `Shortcuts`/`Actions` for `Enter`, `P`, `D`, `E` and the
  arrow keys.

## Error handling

- Missing media (corrupt or evicted) → a placeholder with "Original unavailable" and no
  crash. The raw text stays readable.
- Audio decode failure → the waveform shows a flat line with a "Play original" fallback
  that uses the platform player.
- A sweeper exception on one card → logged, and the rest continue. It retries on the
  next sweep.

## Testing strategy

- `vesper_core`:
  - Urgency properties.
  - **PBT P3 (stateful)**: a model of cards with random commands (`advanceClock(±Δ)`,
    `setExpiry`, `clearExpiry`, `pin`, `unpin`, `edit`, `sweep`) against an in-memory
    repository using the same deletion guard. It checks that permanent cards are never
    deleted, expired ones are deleted exactly once, and that no thread, action item or
    mention references a deleted card.
- App:
  - Widget tests for card anatomy per modality and for the failed-state retry icon.
  - Golden tests for the card states fresh, misted, pinned, ember calm, ember urgent,
    table and voice.
  - A sweeper test with a fake clock (on-screen animation path and off-screen path).
  - Chip dispatch reaching the reducer.
  - Drawer navigation (`Esc`, arrow keys).
  - Inline edit persistence through re-digestion.
- Evidence: a GIF of the ash dissolve and of the ember breathing (`browser-recording`).
