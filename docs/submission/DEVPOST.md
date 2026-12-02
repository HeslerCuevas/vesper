# Vesper — Devpost submission copy

Paste each section into the matching Devpost field.

- **Category:** Costume Contest
- **Live demo:** https://d24xrmnynlk179.cloudfront.net (opens into a pre-seeded Guest Vault, no sign-up)
- **Repository:** https://github.com/HeslerCuevas/vesper (AGPL-3.0, `.kiro/` tracked at the root)
- **Built with:** Flutter, Dart, Riverpod, Drift/SQLite (WASM on web), AWS CDK, Lambda, Bedrock (Claude Haiku/Sonnet 4.5, Titan Text Embeddings V2), Amazon Transcribe, S3, CloudFront, DynamoDB, Kiro, Kiro Crew

## Tagline

A memory vault that haunts you into remembering.

## Project description

### The problem

Notes apps ask you to file things at the moment you have the least patience for it. So
people dump thoughts into chats with themselves, screenshots folders and voice memos, and
never find them again. Capture is fast. Recall, follow-through and noticing that two notes
disagree are not.

### What Vesper does

Vesper is a local-first capture app for web and Android. You drop text, links, screenshots,
PDFs or hold-to-record voice into one bar. The card appears in under 50 ms and digestion runs
in the background: a crew of AI agents turns the capture into a retro Index Card with a
headline, tags, OCR, a timestamped transcript, mood, color palette, people, tasks and dates.
If the backend is unreachable, a deterministic on-device digester takes over, so capture
never blocks.

The interface is the "costume": every haunting effect has a job.

- **Mists of Forgetfulness.** Cards you have not touched sink into mist. Hover or tap with
  the lantern and they clear. Pinned cards never fade. Text stays at WCAG AA contrast at every
  fade level.
- **Cursed Embers and Ash Dissolve.** Deadlines glow and breathe as embers. Notes with an
  expiry rule burn into ash when the timer ends, and a card with no expiry is never deleted.
- **Contradiction Detector.** When a new note disagrees with an older one (a changed date, a
  different price), Vesper links the two with the conflicting quotes side by side, as a
  Phantom Double-Exposure.
- **Séance Planchette and Astral Threads.** Search is hybrid (full-text plus local vectors,
  rank-fused) and answers with citations. A planchette locks onto results and threads relate
  memories.
- **Astral Sea.** A zoomable map of your whole vault, clustered by meaning, with a daily
  Serendipity bottle that surfaces a forgotten memory.
- **Compile.** Select cards and compile them into a brief with citations to the source cards.
- **Temporal Grimoire.** A calendar and living to-do list built from the dates and tasks the
  agents found. Each item has one-tap complete, snooze, reschedule or dismiss, and the card
  chip and the Grimoire always agree. The Micro-Step Splitter breaks a task into 3 to 5
  ten-minute steps placed only in free slots.
- **EVP Spirit-Box player, voice-to-table and Brain Dump slicing.** Voice notes get waveforms
  and word-level transcripts. A rambling recording is split into topic cards. A spoken list
  becomes a table.
- **Procedural sound.** Whisper, chime and crackle are synthesized at runtime. There are no
  audio files, and sound is off until the first gesture.
- **People Dossiers, Memory Echo and notifications.** Dossiers collect everything about a
  person, and Echo resurfaces related memories at the right time.

### How it is built

- Flutter app (web and Android, iOS-ready) with Riverpod, go_router and freezed.
- `packages/vesper_core`: pure Dart domain logic (decay, expiry, threads, temporal parsing,
  search scoring, the Grimoire reducer, the sound synth) with property-based tests.
- Drift/SQLite with FTS5 (WASM on web). The vault is local-first.
- AWS CDK backend: HTTP API and Lambda running the Séance Crew (Archivist, Seer, Medium,
  Chronomancer, Oracle) over Bedrock and Transcribe, with S3, DynamoDB quotas, CloudFront for
  the web app, and GitHub OIDC deploy roles.
- JSON Schemas in `contracts/` are the single source of truth for the wire format. Dart
  models, zod schemas and crew schemas are checked against the same fixtures.
- Vault export (JSON plus media zip) and an insights importer, so an outside agent can read
  the vault and write back validated, additive insights.

### Accessibility and polish

Guideline tests per screen, semantics labels, a reduced-motion matrix that covers every
mechanic, a first-run welcome strip with suggestion chips, and layouts checked at 390x844,
1280x720 and 1440x900. Performance notes and their limits are recorded honestly in
`docs/evidence/*/PERF.md`.

## How Kiro was used

Vesper was built with Kiro as the engineering process, not as a code-completion add-on. Every
artifact below is in `/.kiro` in the repository.

### Spec-driven development (six specs)

Each feature area is a spec with `requirements.md` (EARS criteria traced to SRS IDs),
`design.md` and `tasks.md`, executed in stages with a review checkpoint between them:

1. `01-foundation`: domain model, `vesper_core`, storage, design system, Guest Vault.
2. `02-capture-digestion`: single-doorway capture, Brain Dump, the Séance Crew, AWS backend.
3. `03-browse-triage`: index cards, inspection drawer, Smart Expiry, mist, embers, ash, EVP.
4. `04-retrieval-synthesis`: hybrid search, planchette, Compile, contradictions, dossiers,
   Astral Sea, serendipity.
5. `05-temporal-grimoire`: calendar, living to-dos, micro-steps, notifications, Memory Echo.
6. `06-release-demo`: CI/CD, live deploy, procedural sound, vault export and insights import,
   accessibility and performance passes, docs and submission.

Task lists drove commits: each top-level task ends in a commit on `develop`, and `tasks.md` is
updated with what was done and what was deliberately skipped or left to the human (credentials,
recording, publishing).

### Steering docs

Twelve steering files keep every session consistent. Always-on files carry the product vision,
UX guardrails, Kiroween compliance rules (HACK-01 to HACK-07), git workflow, tech stack,
repo structure and security. File-matched files load only where they matter: the design system
for `app/**`, responsive rules for `app/lib/**`, the PBT plan for tests, and the crew pipeline
for backend, crew and contracts. The SRS is pulled in on demand with `#srs`.

### Agent hooks

Six hook files automate the checks a person would forget: `dart format` and `dart analyze
--fatal-infos` plus a design-token guard on every Dart save; the PBT suites on every
`vesper_core` edit; an agent that syncs Dart models, zod schemas and crew fixtures when a JSON
Schema changes; a `.kiro` gitignore guard, secrets scan and a block on pushes to `main` and
force pushes; session-start context (branch, deadline countdown, next task); and spec and
docs sync.

### Custom agents

Five agents in `.kiro/agents/`: `vesper-architect` (specs and scope), `vesper-ui-crafter`
(Flutter and the spooky mechanics), `vesper-pbt-auditor` (invariant suites),
`vesper-prompt-smith` (crew prompts, schemas and evals) and `vesper-first-run-judge`, a
read-only reviewer that sees only screenshots, as a stranger would. It reviewed the first-run
stills twice; its top three findings (an open detail pane on first run, a truncated hint, no
Astral Sea legend) were verified against the images and fixed. Findings it got wrong were
recorded as not acted on, in `docs/evidence/phase6-stage2/REVIEW.md`.

### MCP servers

The official `dart mcp-server`, AWS documentation lookups, and our own `vesper-vault` server
(`tools/vesper_vault_mcp`, built on `dart_mcp`): six read-only tools that validate a vault
against the schemas and preview decay and expiry.

### Property-based testing

`kiri_check` suites in `vesper_core` encode ten invariants, each tagged and run at 300
iterations in CI: decay bounds and contrast, expiry safety (a card without `expiresAt` is
never deleted, and one past its time is removed exactly once with its threads and tasks),
Brain Dump slice integrity, task-sync convergence (any mix of chip and Grimoire commands ends
in the same state as the single reducer), thread-graph symmetry, temporal resolution,
micro-step placement, serialization round-trips, search-score bounds and citation validity.
Stateful properties use a simple model and command generators, and all time comes from an
injected clock that is driven through jumps, including backwards ones. We checked the
properties by mutation: removing the idempotence guard, or making snooze ignore the current due
date, makes P5 fail. Shrunk counterexamples are kept as named regression tests.

### Kiro Crew and workflow automation

Kiro Crew was the orchestration layer around Kiro: staged execution of each spec with a
decision checkpoint per stage, parallel sub-agents for independent tasks, a clean-tree
pre-flight and a full test run before each commit, and screenshot and GIF evidence captured
per phase in `docs/evidence/`. The `frontend-design-workflow`, `web-verify`, `living-ui` and
`browser-recording` skills shaped how UI work was proven. The Séance Crew itself (five
agents with schemas, fixtures and evals) lives in `crew/` and runs in production as the Lambda
conductor. A separate packaged Kiro Crew App was scoped in spec 06 and dropped to keep the
submission self-contained.

## What we learned

- Specs with traced requirements made later stages cheap: each stage started from a checked
  design instead of a conversation.
- Property tests found the bugs unit tests missed, mostly around time (DST days, clock moving
  backwards, equal timestamps).
- A reviewer agent with no project context finds first-run problems the builder no longer
  sees.

## What is next

Profile-mode Chrome benchmarks, deferred imports and font subsetting (open items in
`docs/evidence/phase6-stage2/PERF.md`), and a signed Android release from a tagged build.
