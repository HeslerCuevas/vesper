# Requirements Document — 03 Browse & Triage

## Introduction

This spec turns digested cards into a calm, scannable archival desk (SRS Phase 3). It
covers:

- the complete Index Card anatomy and the inspection drawer;
- zero-effort action chips;
- Smart Expiry with Cursed Embers and the Ash Dissolve;
- pinning;
- EVP Spirit-Box waveform playback with Brain Dump fracture lines.

The decay and mist visuals come from spec 01. The contradiction visuals (Phantom
Double-Exposure) are in spec 04.

## Glossary

- **Inspection drawer** — the card detail view: a side drawer on expanded/large, a bottom
  sheet on medium, a full-screen route on compact.
- **Action chip** — an inline one-tap control for an extracted task, date or expiry.
- **Sweeper** — the scheduler that dissolves cards whose `expiresAt` has passed.

## Requirements

### Requirement 1: Uniform Index Card anatomy

**User Story:** As a user, I want every memory to look like the same clean index card,
so that I can scan voice notes, receipts and links the same way.
**Traces:** REQ-BRW-01, GR-04, GR-05

#### Acceptance Criteria

1. EVERY card SHALL render, in this order:
   - the serif headline (or the raw-text first line while divining);
   - a 2-line preview, or a structured table preview (first 3 rows), or an image
     thumbnail with a preview;
    - an optional warm-stone waveform for audio (modality is told by the icon and the preview, not by badges);
    - the quiet timestamp ("Today, 8:12 PM"), in Inter 12 with tabular figures;
    - nothing else: task and expiry actions live in the detail drawer and on hover or focus (a card with an open task shows one small inline line, never chip rows).
2. Voice cards SHALL show a compact EVP waveform with a play control directly on the card.
3. Link cards SHALL show the favicon, domain and archived title. Image cards SHALL show
   a thumbnail that opens the full-resolution original in one click or tap.
4. Cards SHALL keep a consistent height rhythm per breakpoint (preview clamped), so that
   the grid scans cleanly.
5. A card with `digestionStatus = failed` or failed steps SHALL show its raw content
   fully readable plus a subtle retry icon (spec 02, Requirement 7.4).

### Requirement 2: Inspection drawer

**User Story:** As a user, I want to open any card and see everything about it, so that
the original and the AI's understanding sit side by side.
**Traces:** REQ-BRW-02, GR-04, REQ-POL-01

#### Acceptance Criteria

1. WHEN the user clicks or taps a card THE inspection view SHALL open with a 220–280 ms
   transition (instant under reduced motion) and play the soft paper whisper if audio is on.
2. THE inspection view SHALL show:
   - the full raw text;
   - the full transcript with an interactive EVP player;
   - the full-resolution image viewer with zoom;
   - the archived link summary with bullets, the snapshot and an "Open original" link;
   - the OCR text;
   - the visual palette swatches;
   - the comparison table.
3. THE inspection view SHALL allow optional inline editing of the headline and tags, and
   SHALL NEVER require it. Edits mark those fields `userEdited` so re-digestion keeps them.
4. THE inspection view SHALL include sections for Connected Memories, Contradiction Alerts
   and linked People Dossiers. Their content is filled in by spec 04.
5. THE inspection view SHALL provide "Download original" for every raw media item.
6. WHEN the inspection view opens THE card's `lastInteractedAt` SHALL update.
7. `Esc` SHALL close the drawer, and arrow keys SHALL move to the previous/next card.

### Requirement 3: Zero-effort action chips

**User Story:** As a user, I want detected tasks and dates as one-click chips on the card,
so that I can act without opening a calendar.
**Traces:** REQ-BRW-03, GR-06, REQ-ACT-02 (sync)

#### Acceptance Criteria

1. WHEN a card has open action items THE inspection drawer SHALL show the controls
   `Mark done`, a due-date control and `Dismiss` for up to 2 items, plus "+N more". THE same
   controls SHALL appear on the card on hover or keyboard focus. A resting card SHALL show
   at most one quiet inline line about an open task or an expiry, and no row of chips.
2. WHEN the user taps a chip THE system SHALL dispatch the corresponding command to the
   shared ActionItem reducer (spec 05), and both the card and the Grimoire SHALL reflect the
   new state within one frame (PBT P5).
3. THE date chip SHALL open a compact picker offering `+1 day`, `+1 week` and "Pick date"
   (reschedule), with no required fields.
4. Completed items SHALL show a struck-through control with an Undo affordance for 5 seconds.

### Requirement 4: Smart Expiry and Self-Destruct (Innovation #4)

**User Story:** As a user saving a Wi-Fi password or parking spot, I want temporary notes
to clean themselves up, so that my vault stays tidy without risking real notes.
**Traces:** REQ-BRW-04, REQ-SPK-03, GR-03, PBT P3

#### Acceptance Criteria

1. WHEN a capture states expiry intent THE card SHALL carry the extracted `expiresAt`
   (spec 02), and the card SHALL offer an "Expires in …" chip to adjust or cancel it.
2. THE card menu SHALL offer expiry presets `2h`, `24h`, `7d` and "Never" (clear).
3. WHILE a card has an active expiry THE stream SHALL pin it near the top in an "Expiring"
   lane, ordered by soonest, with a live countdown (mm:ss under 1 hour).
4. WHEN `expiresAt <= now` THE sweeper SHALL run the Ash Dissolve animation (if the card is
   visible) and then call `deleteExpiredCard`. Cards that aren't visible SHALL be deleted
   without animation.
5. THE sweeper SHALL run at app start, on resume, and on a timer aligned to the next
   `expiresAt`. A card with `expiresAt == null` SHALL never be deleted under any clock or
   state transition (PBT P3).
6. WHEN a card dissolves THE system SHALL play the ember crackle (if audio is on) and trigger
   heavy haptic feedback on mobile.
7. Pinning a card SHALL NOT cancel its expiry, but setting "Never" SHALL.

### Requirement 5: Cursed Embers — urgency glow

**User Story:** As a user, I want approaching deadlines and expiries to warm the card
quietly, so that I feel urgency calmly without alarms.
**Traces:** REQ-SPK-03, GR-05, `design-system.md` (restrained embers: no border, no glow)

#### Acceptance Criteria

1. WHILE a card has an active expiry or an open action item due within 72 hours THE card
   SHALL show a quiet terracotta wash rising from its bottom edge *inside* the card,
   breathing slowly. THE card SHALL NOT get a colored border or an outer glow.
2. THE wash intensity SHALL be 0.04 alpha when 24 hours or more remain, rising to 0.10
   under 2 hours, including when overdue. Urgency is carried by intensity and rhythm,
   never by a second hue. The countdown text SHALL use `accentText`.
3. THE breathing period SHALL shorten from 6 s (calm) to 2.4 s (urgent) as urgency rises.
4. WHILE motion is reduced THE wash SHALL show its intensity statically.
5. THE wash SHALL sit behind the text and SHALL NOT reduce text contrast.

### Requirement 6: Pin and preserve

**User Story:** As a user, I want evergreen notes to stay crisp forever, so that reference
material never fades.
**Traces:** REQ-BRW-05, REQ-SPK-01

#### Acceptance Criteria

1. THE card SHALL offer one-click pin and unpin (card menu, drawer header, `P` on a
   focused card, and swipe right on mobile).
2. WHILE pinned THE card SHALL have prominence 1.0, show a small terracotta pin icon, and
   float within a "Pinned" lane on the stream (collapsible). The tab `Pinned` lists them.

### Requirement 7: EVP Spirit-Box waveform playback

**User Story:** As a user, I want voice notes to look like scannable waveforms I can jump
into, so that audio stops being an opaque blob.
**Traces:** REQ-SPK-05, REQ-DIG-01, REQ-RET-05 (jump target), GR-04

#### Acceptance Criteria

1. THE app SHALL render every audio clip as rounded vertical bars in warm stone (the
   quiet waveform), the played part in alabaster, computed from a downsampled peak
   envelope (stored at digestion, about 400 peaks per clip).
2. WHEN the user taps or clicks a waveform position THE player SHALL seek to that second
   (±0.25 s) and play.
3. Brain Dump master cards SHALL draw flat 1 dp terracotta vertical fracture lines (no glow,
   no blur) at topic boundaries, and each segment SHALL be labeled with its child card
   headline, without labels overlapping. Tapping a segment SHALL play from its exact start.
4. THE transcript in the drawer SHALL highlight the segment that's playing, and tapping a
   segment SHALL seek to its `startSec`.
5. THE player SHALL expose `openAt(cardId, seconds)` for search hits (spec 04).
6. Child Brain Dump cards SHALL play only their slice of the master audio.

### Requirement 8: Quick triage gestures and keyboard

**User Story:** As a user, I want to triage fast with thumbs or keys, so that keeping the
vault tidy takes seconds.
**Traces:** REQ-BRW-03, REQ-BRW-05, `responsive.md`

#### Acceptance Criteria

1. ON touch devices, swiping a card right SHALL pin or unpin it, and swiping left SHALL
   reveal Done, Snooze and Expire options, with haptic ticks.
2. ON keyboard, the focused card SHALL support `Enter` (open), `P` (pin), `D` (mark first
   task done) and `E` (expiry presets).
