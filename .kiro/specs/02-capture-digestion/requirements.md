# Requirements Document — 02 Capture & Digestion

## Introduction

This spec covers Phase 1 (Zero-Friction Capture) and Phase 2 (Silent Background
Digestion):

- the single-doorway capture bar and the mobile capture dock;
- combo drops, the location and weather stamp, and Brain Dump mode;
- the outbox that makes digestion resilient;
- the on-device Scribe fallback;
- the Séance Crew definitions;
- the AWS backend that runs the crew.

It ends with the crew re-digesting the Guest Vault, replacing the v0 seed from spec 01.

## Glossary

- **Capture** — one submission from the capture bar. It may hold several raw inputs.
- **Outbox** — a persistent local queue of digestion jobs.
- **Scribe** — deterministic on-device extraction (URLs, explicit dates, expiry phrases,
  context stamp, local headline/tags).
- **Séance Crew** — the backend agents Archivist, Seer, Medium, Chronomancer and Oracle.
- **Conductor** — the Lambda that runs the crew DAG for one capture.

## Requirements

### Requirement 1: Single-doorway capture bar

**User Story:** As a scattered capturer, I want one box that takes anything, so that I
never stop to choose a note type.
**Traces:** REQ-CAP-01, GR-01, GR-02

#### Acceptance Criteria

1. THE capture surface SHALL accept typed or pasted text and Markdown, one or more URLs,
   images, screenshots and PDFs (picker, paste with `Ctrl/Cmd+V`, drag-and-drop on web),
   and voice recordings, with no mode selector and no required fields.
2. WHILE the layout is compact THE capture surface SHALL be a bottom dock in the thumb
   zone that rises above the software keyboard. WHILE medium or wider it SHALL be a
   composer docked to the stream.
3. WHEN the user presses `Enter` (without Shift) or the send button THE system SHALL
   submit the capture. `Shift+Enter` SHALL insert a newline.
4. WHEN the user presses and holds the mic button THE system SHALL record, show a live
   EVP waveform, give haptic feedback on start (mobile), and submit on release. Sliding
   away before release SHALL cancel.
5. WHEN the user taps the mic button on a pointer device THE system SHALL toggle recording
   (click to start, click to stop and send).
6. THE draft text and attachments SHALL persist locally until sent, so that a reload never
   loses an unsent capture.
7. IF microphone permission is denied THE system SHALL keep text and attachments working
   and show a one-line inline hint, never a blocking dialog.

### Requirement 2: Optimistic, zero-spinner insertion

**User Story:** As a user, I want my thought on screen the instant I send it, so that
capture feels as fast as messaging myself.
**Traces:** REQ-CAP-02, NFR-01, GR-02

#### Acceptance Criteria

1. WHEN a capture is submitted THE system SHALL persist the card and render it at the top
   of the stream in under 50 ms, showing the raw input and a quiet, non-blocking
   "Divining..." status line (sentence case, muted stone, slow opacity pulse; never a
   badge, pill or shimmer bar).
2. THE UI SHALL never block input, navigation or scrolling while uploads or digestion run.
3. WHEN digestion completes THE card SHALL update in place (headline, preview, badges,
   chips), the "Divining..." line SHALL disappear (there is no permanent "Indexed" badge
   on a resting card), and the crystal chime SHALL play if audio is on.

### Requirement 3: Multi-modal combo drops

**User Story:** As a user, I want a screenshot plus a caption or voice explanation saved
together, so that context stays attached to what it explains.
**Traces:** REQ-CAP-03

#### Acceptance Criteria

1. WHEN a capture contains more than one raw input (any mix of text, URLs, images, files
   and one voice clip) THE system SHALL store them as ONE card with ordered raw inputs. The
   combo and its modalities SHALL be shown in the detail drawer (and at most as a single
   restrained monochrome Lucide icon on the card), never as all-caps badges or per-modality
   pills on a resting Index Card.
2. THE digestion pipeline SHALL digest the bundle jointly, so that the caption or voice
   explanation informs the headline, tags and tasks of the whole card.

### Requirement 4: Location and weather stamp (Innovation #1)

**User Story:** As a user, I want each memory stamped with where, what weather and when,
so that I can recall "that place I saved while it was raining".
**Traces:** REQ-CAP-04, NFR-06

#### Acceptance Criteria

1. WHEN a capture is submitted THE Scribe SHALL record the local timestamp, day of week
   and time of day immediately.
2. WHERE location permission is granted THE system SHALL resolve an approximate place
   name (neighborhood or city), the current weather condition and the temperature in °C
   in the background, and attach them to the card without delaying insertion.
3. IF permission is denied, the lookup fails, or it takes more than 8 s THE card SHALL keep
   the time-only stamp, with no error shown.
4. THE detail drawer SHALL show the stamp as one plain sentence under the timestamp, for
   example "In Santo Domingo, 27 degrees and raining", with no all-caps labels or separator
   chains, and the app SHALL NOT store raw coordinates on the card.
5. THE stamp fields SHALL be indexed for search (spec 04).

### Requirement 5: Brain Dump continuous stream (Innovation #2)

**User Story:** As someone who thinks out loud, I want to ramble for minutes about many
things and get separate cards, so that one walk-and-talk becomes organized notes.
**Traces:** REQ-CAP-05, REQ-SPK-05, REQ-DIG-01

#### Acceptance Criteria

1. THE capture surface SHALL offer a Brain Dump toggle that records continuously for up
   to 10 minutes, with an elapsed timer and a live waveform.
2. WHEN a Brain Dump stops THE system SHALL insert one master card immediately
   ("Divining..."), and after digestion SHALL create N child cards, one per detected topic,
   each linked via `brainDumpParentId` and holding `{startSec, endSec}` into the master
   audio.
3. FOR every child slice THE system SHALL guarantee `0 ≤ startSec < endSec ≤ totalDuration`,
   slices SHALL NOT overlap, and each boundary SHALL fall on a word boundary (PBT P4).
4. THE master audio SHALL remain stored unmodified (GR-04). Child cards SHALL play their
   slice of the master.

### Requirement 6: Voice-to-Structured-Table (Innovation #3)

**User Story:** As a user comparing options out loud, I want a clean comparison table, so
that I can scan my own verbal research.
**Traces:** REQ-CAP-06

#### Acceptance Criteria

1. WHEN a voice or text capture compares two or more options across one or more
   attributes THE digestion pipeline SHALL produce `structuredTable {headers, rows}`. The
   table is shown in the detail drawer, and the card MAY carry one restrained monochrome
   Lucide table icon, never an all-caps `TABLE` badge.
2. THE table SHALL have at least 2 columns and 2 rows, rows SHALL have exactly
   `headers.length` cells, and unknown values SHALL be "—" rather than invented values.
3. THE card SHALL keep the transcript and playable audio alongside the table.

### Requirement 7: Resilient digestion via the outbox

**User Story:** As a user, I want captures to digest whenever they can and never vanish,
so that bad connectivity never costs me a thought.
**Traces:** REQ-DIG-05, NFR-04, GR-02, GR-04

#### Acceptance Criteria

1. WHEN a card is created THE system SHALL enqueue a digestion job in the persistent
   outbox in the same transaction.
2. THE outbox worker SHALL upload media, submit the digest request, poll for the result,
   and apply it. It SHALL retry with exponential backoff (2 s → 5 min, jittered), resume
   after app restart, and run one job per card at a time.
3. IF the backend is unreachable for more than 30 s, returns `quota_exhausted`, or no API
   URL is configured THE system SHALL apply local Scribe digestion, mark the card
   `digestion.mode = local`, and keep the job eligible for a later remote "re-divine".
4. IF any crew step fails THE card SHALL keep all successful outputs, list failed steps,
   and show a subtle retry icon. Tapping it re-queues only the failed steps.
5. THE system SHALL make digest requests idempotent with key `cardId + contentHash`.

### Requirement 8: Scribe — on-device deterministic extraction

**User Story:** As a judge testing offline, I want captures to still get useful
structure, so that the app never looks broken.
**Traces:** NFR-04, REQ-ACT-01, REQ-BRW-04

#### Acceptance Criteria

1. THE Scribe SHALL extract URLs, explicit dates and times ("Dec 4", "12/04", "at 8pm"),
   and common relative phrases ("tomorrow", "next Tuesday", "in 2 hours") resolved
   against the capture timestamp and timezone (PBT P7).
2. THE Scribe SHALL detect expiry intent ("for 24 hours", "delete tomorrow", "expires in
   2 hours", "until Friday") and propose `expiresAt`. It SHALL NOT set an expiry from text
   with no explicit expiry intent.
3. THE Scribe SHALL produce a fallback headline (the first sentence, trimmed to 7 words),
   keyword tags, and to-dos from imperative patterns ("remember to…", "need to…", "buy…").
4. THE Scribe SHALL run in under 10 ms for a 2,000-character capture.

### Requirement 9: Séance Crew digestion

**User Story:** As a user, I want every capture silently turned into a rich, searchable
card, so that I never organize anything myself.
**Traces:** REQ-DIG-01, REQ-DIG-02, REQ-DIG-03, REQ-DIG-04, REQ-ACT-01, REQ-SYN-03 (input), Best Kiro Crew App

#### Acceptance Criteria

1. THE Medium agent SHALL produce a clean, punctuated transcript with segment-level
   `{text, startSec, endSec}` aligned to Transcribe word timestamps (±1 s).
2. THE Seer agent SHALL produce full OCR text, a 1–2 sentence visual description, and
   layout tags. The system SHALL compute the dominant color palette (hex) and human
   color names deterministically from the pixels.
3. THE Archivist agent SHALL fetch every captured URL server-side (with SSRF protection)
   and produce title, favicon/preview URL, a clean text snapshot of up to 12k characters,
   and 2–3 summary bullets, so that the memory survives link rot.
4. THE Archivist agent SHALL produce a 3–7 word headline, 2–5 topic tags, named entities
   (people, places, orgs, books, tools, prices), and a mood profile
   `{primaryVibe, tags}` from the vocabulary {inspired, stressed, excited, skeptical,
   funny, urgent, reflective, calm, curious, frustrated}.
5. THE Chronomancer agent SHALL extract action items and temporal anchors resolved
   against the capture timestamp and timezone, the expiry rule, and `isGoal`, with 3–5
   ten-minute micro-steps for goals (scheduling is in spec 05).
6. THE Oracle agent SHALL receive the new digest plus up to 5 nearest neighbor summaries
   chosen by the client, and SHALL return contradictions (confidence ≥ 0.7), thread
   explanations and dossier trait updates.
7. EVERY agent output SHALL validate against its schema in `crew/schemas/`, with one repair
   retry, and invalid output SHALL fail only that step.
8. THE backend SHALL return a 512-dimension Titan V2 embedding for each digested card.

### Requirement 10: Backend service

**User Story:** As the developer, I want a small, secure, cheap backend, so that the live
demo runs reliably for judges at minimal cost.
**Traces:** NFR-04, NFR-06, HACK-05

#### Acceptance Criteria

1. THE backend SHALL expose `POST /v1/uploads` (presigned PUT), `POST /v1/digest`,
   `GET /v1/digest/{jobId}`, `POST /v1/embed`, `POST /v1/context` (place + weather),
   `POST /v1/synthesize` and `POST /v1/compile` (the last two are implemented in spec 04).
2. THE backend SHALL validate every request body against `contracts/` and reject invalid
   requests with a typed 400 error.
3. THE backend SHALL enforce a per-IP daily quota and burst throttling, and SHALL return
   `429 {code: "quota_exhausted"}` when exceeded.
4. THE backend SHALL hold no AWS keys. Lambdas SHALL use least-privilege execution roles
   scoped to the specific Bedrock models, the Transcribe API, the media bucket and the
   jobs table.
5. THE media bucket SHALL block public access, expire uploads after 7 days, and serve
   reads only through short-lived presigned URLs.
6. THE infrastructure SHALL be defined in AWS CDK, deployable with one command, and SHALL
   include an AWS Budgets alarm.

### Requirement 11: Crew evals and crew-digested Guest Vault

**User Story:** As the developer, I want measurable prompt quality and a seed vault made by
the real crew, so that demo data reflects what the product actually does.
**Traces:** REQ-DEMO-01, Best Kiro Crew App, SRS §8.4

#### Acceptance Criteria

1. THE `crew/evals` suite SHALL run each agent against at least 6 golden fixtures and
   report schema validity and key-field accuracy (headline present, expected entities,
   expected dates, table shape, contradiction detected).
2. WHEN a prompt changes THE eval report SHALL be regenerated and committed. A drop in
   schema validity below 100% SHALL fail the run.
3. THE seed build script SHALL run the crew over the Phase 1 typed Dart seed definitions
   (`packages/vesper_core/tool/seed/guest_vault_source.dart`, exported to JSON by a small
   export step) and write `app/assets/seed/guest_vault.json`, including embeddings. There
   SHALL be no second hand-maintained `guest_vault.source.yaml`.
