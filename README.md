# Vesper

**Zero-friction multi-modal capture meets a haunting, self-organizing memory vault.**

Vesper feels as fast as texting yourself on WhatsApp. Drop text, links, screenshots or
voice into one bar, and a crew of AI agents silently turns each capture into a clean
retro Index Card: headline, tags, OCR, transcript, mood, color palette, people, tasks
and dates. Then the haunting interface does the remembering for you. Stale cards sink
into mist (and clear under your lantern), deadlines glow like embers, expiring notes
burn into ash, and searching summons a quiet planchette that threads related memories
together.

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)
[![Live demo](https://img.shields.io/badge/live-web_app-7b5ea7)](https://d24xrmnynlk179.cloudfront.net)

Built for **Kiroween 2026** — Costume Contest category.

| | |
|---|---|
| Live web app | [d24xrmnynlk179.cloudfront.net](https://d24xrmnynlk179.cloudfront.net) (opens straight into a pre-seeded Guest Vault, no sign-up) |
| Android APK | Built by `release.yml` on `v*` tags and attached to [GitHub Releases](https://github.com/HeslerCuevas/vesper/releases) |
| Demo video | _link added at submission_ |
| Submission copy | [`docs/submission/DEVPOST.md`](docs/submission/DEVPOST.md), [`docs/submission/DEMO_SCRIPT.md`](docs/submission/DEMO_SCRIPT.md) |

### Screenshots and evidence

| First run (desktop) | Astral Sea | Compile |
|---|---|---|
| ![First run](docs/evidence/phase6-stage2/judge-round2/first-run-1440x900.png) | ![Astral Sea](docs/evidence/phase6-stage2/judge-round2/astral-sea-1280x720.png) | ![Compile bar](docs/evidence/phase6-stage2/judge-round2/compile-bar-1280x720.png) |

More: [ember breathing](docs/evidence/phase3/ember-breathing-1280x720.gif),
[ash dissolve](docs/evidence/phase3/ash_dissolve.gif),
[planchette lock-on](docs/evidence/phase4-stage1/planchette-lock-on-1280x720.gif),
[Grimoire](docs/evidence/phase5-stage1/grimoire-1440x900.png),
[phone first run](docs/evidence/phase6-stage2/judge-round2/first-run-390x844.png).
Per-phase notes sit next to the images in `docs/evidence/`.

## Features

- **Single doorway capture** — text, Markdown, URLs, images/PDFs, hold-to-record voice
  and combo drops in one bar. The card appears in under 50 ms; digestion runs in the
  background.
- **Silent digestion** — transcripts with timestamps, OCR, visual description, color
  palette and layout tags, archived link summaries, headline, tags, entities, mood,
  tasks and dates.
- **11 innovations** — location & weather stamps, Brain Dump slicing, voice-to-table,
  Smart Expiry, mood search, color/layout search, Contradiction Detector, the Astral
  Sea memory map, People Dossiers, Serendipity Shuffle and the Micro-Step Splitter.
- **Temporal Grimoire** — calendar, living to-dos and reminders extracted automatically,
  each with one-tap complete, snooze, reschedule or dismiss.
- **Functional haunting** — Mists of Forgetfulness, Séance Planchette & Astral Threads,
  Cursed Embers & Ash Dissolve, Phantom Double-Exposure, EVP waveforms, the Astral Sea.
  Every effect has a job, and text always stays at WCAG AA contrast.

## Architecture

```
Flutter app (web + Android, iOS-ready)            AWS (CDK)
├─ Riverpod 3 · go_router · freezed               ├─ CloudFront + S3  → Flutter web
├─ Drift/SQLite + FTS5 (WASM on web)              ├─ HTTP API + Lambda (Node 22)
├─ local vector search + rank fusion              │   └─ Séance Conductor (crew DAG)
├─ outbox queue → POST /digest ─────────────────► ├─ Bedrock: Claude Haiku/Sonnet 4.5,
├─ Scribe: offline dates/URLs/expiry fallback     │   Titan Text Embeddings V2
├─ fragment shaders + CustomPainter effects       ├─ Amazon Transcribe (word timestamps)
└─ procedural sound synthesis                     └─ S3 media · DynamoDB jobs & quotas

packages/vesper_core  pure Dart domain logic + property-based tests
crew/                 Séance Crew prompts, schemas, fixtures, evals 
contracts/            JSON Schemas — single source of truth for the wire format
```

The vault is **local-first**. The live demo opens straight into a pre-seeded Guest Vault
with no sign-up. If the AI backend is unreachable, Vesper falls back to deterministic
local digestion and lexical search.

### The Séance Crew

| Agent | Job |
|---|---|
| Scribe (on device) | URLs, explicit dates, expiry phrases, location & weather stamp |
| Archivist | Headline, summary, tags, entities, mood, archived link summary |
| Seer | OCR, visual description, layout tags |
| Medium | Transcript segments, Brain Dump topic slicing, comparison tables |
| Chronomancer | Tasks, deadlines, expiry rules, micro-steps |
| Oracle | Contradictions, thread explanations, serendipity, dossier traits |

## Repository layout

```
.kiro/                 specs, steering, hooks, custom agents, MCP config
app/                   Flutter app
packages/vesper_core/  domain logic + PBT
tools/vesper_vault_mcp Dart MCP server for vault inspection
backend/               AWS CDK + Lambda (TypeScript)
crew/                  Séance Crew definitions
contracts/             JSON Schemas
tool/hooks/            hook scripts
docs/                  write-up, friction log, demo script
```

## Local setup

Prerequisites:

- Flutter 3.50+ (Dart 3.14+), Chrome for web, Android SDK for the APK
- Node.js 22+ and an AWS account with Bedrock model access (backend only)

```bash
cd app
flutter pub get
flutter run -d chrome --dart-define=VESPER_API_URL=<your-api-url>
```

Without `VESPER_API_URL`, the app runs fully offline on the Guest Vault with local
digestion. The first launch imports the bundled Guest Vault (28 fictional memories, with
generated screenshots and voice clips) with no sign-up; Settings has "Reset Guest Vault".

### Deploying the backend

```bash
cd backend
npm ci
npx cdk deploy      # uses your own AWS profile (aws configure / aws sso login)
```

The stack prints an `ApiUrl` output. Pass it with no trailing slash as
`--dart-define=VESPER_API_URL=...`. The first deploy of this project produced
`https://izndlfeedi.execute-api.us-east-1.amazonaws.com` (public, not a secret; it is also the
default in `.env.example`). A deployed stack can be probed with
`curl.exe -X POST <ApiUrl>/v1/embed -H "content-type: application/json" -d "{\"text\":\"hello\"}"`.
`.env` stays git-ignored and holds your own profile and budget address.

Checks, from the repository root:

```bash
cd app && flutter analyze --fatal-infos && flutter test          # app: widget and guard tests
cd packages/vesper_core && KIRI_RUNS=300 dart test                # domain logic and PBT (PowerShell: $env:KIRI_RUNS='300')
cd tools/vesper_vault_mcp && dart test                            # the vesper-vault MCP server
```

Rebuild the seed after editing `packages/vesper_core/tool/seed/` with
`cd packages/vesper_core && dart run tool/export_seed_source.dart`, then `npm run seed` in `backend/` (see `crew/seed/README.md`).
Web build and the real-browser screenshots in `docs/evidence/phase1/`:
`cd app && flutter build web --release --wasm && dart ../tool/perf/web_shots.dart build/web ../docs/evidence/phase1`.
The scroll benchmark is described in `docs/evidence/phase1/PERF.md`.

## Built with Kiro

Vesper is built spec-first with Kiro. See [`docs/KIRO_ECOSYSTEM.md`](docs/KIRO_ECOSYSTEM.md)
for the full inventory of specs, steering docs, hooks, custom agents, MCP servers,
Kiro Crew apps and skills, and how each one was used.

## License

Vesper is licensed under the **GNU Affero General Public License v3.0** ([AGPL-3.0](LICENSE)).
If you run a modified version as a network service, the AGPL requires you to offer its
source to the users of that service. Third-party asset licenses are listed in
[`docs/ASSET_LICENSES.md`](docs/ASSET_LICENSES.md).
