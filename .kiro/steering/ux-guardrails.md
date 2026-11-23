---
inclusion: always
---

# Golden UX Guardrails (non-negotiable)

These anti-requirements (SRS §1.4) override convenience, schedule pressure and
aesthetics. A change that violates one is a bug, even if a spec task asked for it.

| ID | Never | What it means in code |
|---|---|---|
| **GR-01** | Require folders, titles, categories or tags at capture time | The capture bar has exactly one input and one send action. No required fields, no mode selector, no "choose a folder" step. Tags and headlines are generated, and editing them is optional. |
| **GR-02** | Interrupt capture with modal dialogs or blocking AI spinners | Submitting inserts the card into local storage and the stream immediately (< 50 ms, NFR-01). Digestion runs from the outbox in the background. The only indicator is the non-blocking `Divining…` shimmer badge. Permission prompts (mic, location) appear once, never block the send, and fall back silently if denied. |
| **GR-03** | Automatically delete permanent notes | Decay is visual only. The only code path that deletes a card is Smart Expiry, and it requires an explicit `expiresAt` that the user set or stated ("for 24 hours"). Deleting a card with `expiresAt == null` is impossible by construction and is covered by PBT. |
| **GR-04** | Discard or degrade original raw media | Original audio, full-resolution images and source URLs are stored unmodified and reachable in one click from the card and the drawer. Thumbnails and transcripts are additions, never replacements. |
| **GR-05** | Sacrifice readability for spooky aesthetics | Primary text meets WCAG AA (≥ 4.5:1) in every state, including fully misted. Effects live in margins, borders, backgrounds, transitions and overlays, never on top of the reading surface. |
| **GR-06** | Force rigid manual entry into Calendar or To-Dos | Every extracted task or date offers one-tap Complete, Snooze (+1 day / +1 week), Reschedule and Dismiss ("Not a task"). There is no mandatory form. |

## Zero-friction capture checklist

- The capture bar is always reachable: bottom dock on mobile, composer at the top or
  bottom of the stream on desktop, and `Ctrl/Cmd + K` → "Quick capture".
- Accepts typed text, Markdown, one or many URLs, pasted or dropped images and PDFs,
  and hold-to-record voice. Combo drops (image + caption, image + voice) become ONE card.
- `Enter` sends, `Shift + Enter` adds a newline. Releasing the mic button sends.
- Input is never lost: drafts persist locally, and a failed digestion keeps the raw
  card readable with a subtle retry icon (REQ-DIG-05).

## Non-destructive decay

- Freshness drives visual prominence only. Pinned cards never decay (REQ-BRW-05).
- Hover, keyboard focus, search hits and opening the drawer restore 100% clarity
  instantly (the lantern).
- Interacting with a card updates `lastInteractedAt`, which resets its decay.
