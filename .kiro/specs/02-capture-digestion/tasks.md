# Implementation Plan — 02 Capture & Digestion

Target window: **Nov 26 – Nov 27, 2026**. Depends on spec 01 tasks 1–4 and 7. Each
top-level task ends with a commit pushed to `develop`.

- [x] 1. Scribe in `vesper_core`
  - [x] 1.1 `UrlExtractor` with unit tables
    - _Requirements: 8.1_
  - [x] 1.2 `TemporalResolver` (absolute, relative and times; capture-instant + timezone aware)
    - _Requirements: 8.1_
  - [x] 1.3 PBT **P7**: resolution ≥ capture date, correct weekday, independent of time of day, DST-safe
    - _Requirements: 8.1_
  - [x] 1.4 `ExpiryIntentDetector`, plus a property that appending text with no expiry intent never creates an expiry
    - _Requirements: 8.2_
  - [x] 1.5 `LocalHeuristics` (fallback headline, keyword tags, imperative to-dos) and a < 10 ms benchmark
    - _Requirements: 8.3, 8.4_

- [x] 2. Capture surface
  - [x] 2.1 `CaptureController` with draft persistence and attachments in `MediaStore`
    - _Requirements: 1.1, 1.6_
  - [x] 2.2 Capture bar (medium+) and bottom dock (compact, keyboard-aware); `Enter`/`Shift+Enter`; send button
    - _Requirements: 1.2, 1.3_
  - [x] 2.3 Web paste (images) and drag-and-drop (images/PDFs) via `package:web` DOM listeners (`paste`, `dragover`, `drop`) behind a `WebInputBridge` with a native stub, plus `file_picker` on all platforms. Do NOT add `super_clipboard` / `desktop_drop` (Rust build and WASM issues)
    - _Requirements: 1.1_
  - [x] 2.4 Recorder service (`record`) with the amplitude stream; hold-to-record (cancel on slide) and click-toggle; haptics; inline hint when permission is denied. Normalize the recorded MIME (`audio/webm;codecs=opus` -> `audio/webm`) via `MediaMime.normalize` before storing, so presigned PUT `Content-Type` matches exactly
    - _Requirements: 1.4, 1.5, 1.7_
  - [x] 2.5 Live EVP waveform painter for recording (reused by spec 03 playback)
    - _Requirements: 1.4_

- [x] 3. Optimistic insertion and combo cards
  - [x] 3.1 `CardRepository.insertCapture` transaction (raw inputs, Scribe fields, card, outbox job)
    - _Requirements: 2.1, 3.1, 7.1_
  - [x] 3.2 Quiet sentence-case "Divining..." muted-stone status line (slow opacity pulse) while digesting, in-place update on apply, line disappears once indexed (no "Indexed" badge, no pill, no shimmer bar), chime hook (spec 06 wires the sound)
    - _Requirements: 2.1, 2.3_
  - [x] 3.3 Combo assembly (ordered raw inputs); combo and modality shown as plain rows in the detail drawer, at most one restrained monochrome Lucide icon on the card; no `COMBO` or per-modality badges
    - _Requirements: 3.1_
  - [x] 3.4 Benchmark test: submit → card visible in < 50 ms (p95)
    - _Requirements: 2.1, 2.2_

- [x] 4. Contracts and backend foundation
  - [x] 4.1 `contracts/` schemas for DigestRequest/DigestResult and agent outputs; fixtures; mirrored zod schemas; contract tests on both sides
    - _Requirements: 9.7, 10.2_
  - [x] 4.2 CDK stack: media bucket (block public, 7-day lifecycle, CORS for `PUT`/`GET`/`HEAD` with `Content-Type` allowed), jobs table (TTL), HTTP API with throttling and CORS, Lambda roles with least privilege (Bedrock `InvokeModel` on both `foundation-model/*` and `inference-profile/*`), Budgets alarm
    - _Requirements: 10.1, 10.4, 10.5, 10.6_
  - [x] 4.3 Handlers `uploads` (presign: single key, 5 min, content-type allowlist keyed on the normalized MIME (no `;codecs=` parameters), size caps), `digest-start` (idempotency + async invoke), `digest-status`
    - _Requirements: 10.1, 10.2, 7.5_
  - [x] 4.4 Quota middleware (hashed IP, daily counters, `429 quota_exhausted`)
    - _Requirements: 10.3_
  - [x] 4.5 `embed` (Titan V2, 512-d) and `context` (Open-Meteo + reverse geocode, rounded-coordinate cache) handlers
    - _Requirements: 9.8, 4.2_
  - [x] 4.6 First deploy to the user's AWS account (the user runs `cdk deploy` with their own credentials), recording the API URL in `.env.example` docs
    - _Requirements: 10.6_

- [x] 5. Séance Crew and Conductor
  - [x] 5.1 `crew/agents/*.md` prompts and `crew/schemas/*.output.schema.json` for all five agents
    - _Requirements: 9.1–9.6_
  - [x] 5.2 Bedrock wrapper (Converse, forced tool use, zod validation, one repair retry, throttle backoff)
    - _Requirements: 9.7_
  - [x] 5.3 SSRF-safe fetch + readability snapshot (Archivist input) with unit tests
    - _Requirements: 9.3_
  - [x] 5.4 Deterministic palette (k-means in Lab, k = 5) + color-name lexicon (Seer post-processing)
    - _Requirements: 9.2_
  - [x] 5.5 Transcribe integration (start with `MediaFormat` mapped from the normalized MIME: `audio/webm` -> `webm`, `audio/mp4` -> `mp4`; wait, parse words) feeding Medium
    - _Requirements: 9.1_
  - [x] 5.6 Conductor DAG `[Archivist ∥ Seer ∥ Medium] → Chronomancer → Oracle → embed`, with per-step status and partial results
    - _Requirements: 9.6, 7.4_
  - [x] 5.7 Conductor test with stubbed Bedrock covering partial failure and skipped steps
    - _Requirements: 7.4, 9.7_

- [ ] 6. Outbox worker and applier
  - [ ] 6.1 `OutboxWorker` state machine (upload → digest → poll → apply), backoff, resume on restart, concurrency limits
    - _Requirements: 7.2_
  - [ ] 6.2 LocalDigest fallback (30 s unreachable / quota / no API URL), `mode = local`, re-divine eligibility
    - _Requirements: 7.3_
  - [ ] 6.3 Neighbor selection via provisional embed + local cosine top-5. Empty-text guard: for voice-only or image-only captures with no (trimmed) provisional text, skip `/v1/embed` and pass `neighbors: []`
    - _Requirements: 9.6_
  - [ ] 6.4 `DigestApplier` merge rules (raw inputs untouched, user-touched items kept, Brain Dump children in one transaction)
    - _Requirements: 2.3, 7.4, 5.2_
  - [ ] 6.5 Retry icon re-queues only failed steps
    - _Requirements: 7.4_
  - [ ] 6.6 Worker tests with a fake clock and a fake API (offline, flaky, quota, partial failure)
    - _Requirements: 7.2, 7.3, 7.4_

- [x] 7. Context stamp
  - [x] 7.1 `ContextStamper` (geolocator low accuracy, 8 s timeout, silent fallback, no coordinates on the card) and the plain-sentence stamp formatter
    - _Requirements: 4.1–4.4_

- [ ] 8. Brain Dump and Voice-to-Table
  - [x] 8.1 `snapSlices` in `vesper_core` and PBT **P4**
    - _Requirements: 5.3_
  - [ ] 8.2 Brain Dump toggle (≤ 10 min, timer, waveform), master card, and child card creation on apply
    - _Requirements: 5.1, 5.2, 5.4_
  - [ ] 8.3 Table validation (shape, "—" for unknowns), rendered in the detail drawer; at most one restrained monochrome Lucide table icon on the card, no `TABLE` badge
    - _Requirements: 6.1, 6.2, 6.3_

- [ ] 9. Evals and crew-digested Guest Vault
  - [ ] 9.1 Golden fixtures (≥ 6 per agent) and `npm run eval` with a committed report
    - _Requirements: 11.1, 11.2_
  - [ ] 9.2 Seed export + `npm run seed`: export the Phase 1 typed Dart seed definitions to JSON (`dart run tool/export_seed_source.dart`), digest that JSON with the crew and write `app/assets/seed/guest_vault.json` with embeddings; bump the seed version. No separate `guest_vault.source.yaml`
    - _Requirements: 11.3_

- [ ] 10. Phase checkpoint
  - [ ] 10.1 End-to-end on web and Android: text, URL, screenshot, voice, combo and Brain Dump captures digest remotely; airplane mode produces local digests that re-divine later
  - [ ] 10.2 Commit, push to `develop`, and ask the user to open the `develop → main` PR
