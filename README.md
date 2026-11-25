# Vesper

**Zero-friction multi-modal capture meets a haunting, self-organizing memory vault.**

Vesper feels as fast as texting yourself on WhatsApp. Drop text, links, screenshots or
voice into one bar, and a crew of AI agents silently turns each capture into a clean
retro Index Card: headline, tags, OCR, transcript, mood, color palette, people, tasks
and dates. Then the haunting interface does the remembering for you. Stale cards sink
into mist (and clear under your lantern), deadlines glow like embers, expiring notes
burn into ash, and searching summons a quiet planchette that threads related memories
together.

Built for **Kiroween 2026** — Costume Contest category.

> Status: **in development** (spec-driven). Live URL and APK links will appear here
> when the first release ships.

| | |
|---|---|
| Live web app | _coming soon_ |
| Android APK | _coming soon_ (GitHub Releases) |
| Demo video | _coming soon_ |
| Kiro Crew App | [`vesper-crew`](https://github.com/HeslerCuevas/vesper-crew) _(coming soon)_ |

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
crew/                 Séance Crew prompts, schemas, fixtures, evals (shared with vesper-crew)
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

[MIT](LICENSE)
