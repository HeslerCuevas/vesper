# Implementation Plan — 03 Browse & Triage

Target window: **Nov 28 – Nov 29, 2026** (in parallel with spec 04 search). Depends on
spec 01 and spec 02 tasks 3 and 6. Each top-level task ends with a commit pushed to
`develop`.

- [x] 1. Full Index Card anatomy
  - [x] 1.1 `CardViewModel` + selector providers (per-card rebuilds)
    - _Requirements: 1.1_
  - [x] 1.2 Card body variants: text preview, table preview, thumbnail, link header (favicon/domain/title), `MiniEvp`
    - _Requirements: 1.1, 1.2, 1.3, 1.4_
  - [x] 1.3 Failed and partial digestion state with the retry icon
    - _Requirements: 1.5_
  - [x] 1.4 Widget and golden tests per modality and state
    - _Requirements: 1.1–1.5_

- [x] 2. Inspection view
  - [x] 2.1 Responsive container (drawer / sheet / route) with transition, whisper hook and `touch()` on open
    - _Requirements: 2.1, 2.6_
  - [x] 2.2 Raw section: full text, `InteractiveViewer` image, sanitized link archive, "Open original", "Download original"
    - _Requirements: 2.2, 2.5_
  - [x] 2.3 Derived section: OCR, palette swatches, table, inline headline/tag edit with `userEdited`
    - _Requirements: 2.2, 2.3_
  - [x] 2.4 Slots for Connected Memories, Contradictions and Dossiers (empty states)
    - _Requirements: 2.4_
  - [x] 2.5 Keyboard: `Esc` closes, arrows move to the previous/next card
    - _Requirements: 2.7_

- [x] 3. EVP Spirit-Box player
  - [x] 3.1 Peak envelope extraction (about 400 peaks): downsample live capture amplitudes at save time; `decodeAudioData` on the web and a deterministic fallback on mobile and VM for imported audio; stored in `media.peaks` (Drift v3 migration)
    - _Requirements: 7.1_
  - [x] 3.2 `AudioPlayerService` (`just_audio` only, single active clip, `ClippingAudioSource` for slices); remove `audioplayers`
    - _Requirements: 7.2, 7.6_
  - [x] 3.3 `EvpPainter` (flat 2 dp bars with 3 dp gaps, no glow or blur; progress; tap-to-seek ±0.25 s)
    - _Requirements: 7.1, 7.2_
  - [x] 3.4 Brain Dump fracture lines, segment labels, segment tap-to-play
    - _Requirements: 7.3_
  - [x] 3.5 Transcript list with live highlight and tap-to-seek; `openAt(cardId, seconds)` API
    - _Requirements: 7.4, 7.5_

- [x] 4. Action item controls (UI side)
  - [x] 4.1 Controls for up to 2 items + "+N more" in the drawer and on card hover/focus (resting cards keep one quiet inline line), date picker (`+1 day`, `+1 week`, "Pick date"), 5 s Undo
    - _Requirements: 3.1, 3.3, 3.4_
  - [x] 4.2 Wire chips to `ActionItemReducer` commands (implemented in spec 05 task 1; stub the interface first)
    - _Requirements: 3.2_

- [x] 5. Urgency and Cursed Embers
  - [x] 5.1 `vesper_core.urgencyFor` + `formatCountdown` with properties (monotone in time, bounds, maximum intensity under 2 h)
    - _Requirements: 5.2, 5.3_
  - [x] 5.2 `EmberWash` painter on the ambient clock (inside the card, no border or glow), plus the reduced-motion static state
    - _Requirements: 5.1, 5.4, 5.5_

- [x] 6. Smart Expiry and Ash Dissolve
  - [x] 6.1 Expiry chip + presets (`2h`, `24h`, `7d`, "Never") and `ExpiringLane` with live countdowns
    - _Requirements: 4.1, 4.2, 4.3, 4.7_
  - [x] 6.2 `ExpirySweeper` (start/resume/next-deadline timer, idempotent, only via `deleteExpiredCard`)
    - _Requirements: 4.4, 4.5_
  - [x] 6.3 PBT **P3 (stateful)** against the in-memory repository: permanent cards never deleted, expired ones exactly once, no dangling dependents
    - _Requirements: 4.5_
  - [x] 6.4 `AshDissolveOverlay` (snapshot, wave-front ash pool of 132, `ash.frag` + canvas fallback, slot collapse, 1,200 ms) and the reduced-motion fade
    - _Requirements: 4.4_
  - [x] 6.5 Crackle sound hook + heavy haptic on dissolve
    - _Requirements: 4.6_
  - [x] 6.6 Evidence: GIF of the ember breathing and the ash dissolve at 1280×720
    - _Requirements: 4.4, 5.1_

- [x] 7. Pin and triage gestures
  - [x] 7.1 Pin/unpin everywhere (menu, drawer, `P`, swipe right) + `PinnedLane`
    - _Requirements: 6.1, 6.2_
  - [x] 7.2 Swipe-left tray (Done, Snooze, Expire) with haptics, and keyboard `Enter/P/D/E`
    - _Requirements: 8.1, 8.2_

- [x] 8. Phase checkpoint
  - [x] 8.1 Seeded expiring note dissolves on screen about 8 min after first load; full suite green; goldens updated
  - [x] 8.2 Commit, push to `develop`, and ask the user to open the `develop → main` PR
