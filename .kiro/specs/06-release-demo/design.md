# Design Document — 06 Release, Polish & Demo

## CI/CD (`.github/workflows/`)

| Workflow | Trigger | Jobs |
|---|---|---|
| `ci.yml` | push `develop`, PR → `main` | `dart` (analyze, `vesper_core` tests, KIRI_RUNS=300) · `app` (widget/golden tests, `build web --wasm`, `build apk --release` unsigned) · `backend` (tsc, eslint, vitest, `cdk synth`) · `crew` (schema check of prompts/fixtures; evals only on a manual dispatch to save Bedrock cost) · `ios` (macos-latest, `flutter build ios --no-codesign`, PRs to `main` only) |
| `deploy-web.yml` | push `main`, manual | build web (`--wasm --release --dart-define=VESPER_API_URL=${{ vars.API_URL }}`), assume the OIDC role, `aws s3 sync` (hashed assets with `max-age=31536000, immutable`; `index.html`, `flutter_service_worker.js` and `version.json` with `no-cache`), CloudFront invalidation of `/index.html` and `/` |
| `release.yml` | tag `v*` | decode the keystore from `ANDROID_KEYSTORE_B64`, write `key.properties`, `flutter build apk --release --split-per-abi` + universal APK, create a GitHub Release with the APKs and generated notes |

- **OIDC role** (created by CDK): trust `token.actions.githubusercontent.com` with
  `sub = repo:HeslerCuevas/vesper:ref:refs/heads/main`. Permissions are limited to
  `s3:PutObject/DeleteObject/ListBucket` on the web bucket and
  `cloudfront:CreateInvalidation` on the distribution.
- **Hosting**: a private S3 bucket + CloudFront with OAC, the default root `index.html`,
  a 403/404 → `/index.html` (200) custom error response for SPA routes, a response
  headers policy with a CSP that allows `wasm-unsafe-eval` for Flutter WASM and
  `connect-src` to the API domain, `Cross-Origin-Opener-Policy: same-origin` +
  `Cross-Origin-Embedder-Policy: credentialless` (OPFS storage for Drift on Chromium,
  per the spec 01 task 1.6 spike), and the `application/wasm` content type on upload.
- **Cost**: CloudFront and S3 static hosting cost cents per month. The backend is
  pay-per-use, behind quotas and a Budgets alarm. The local-first Guest Vault means the
  site stays fully functional even if the API is paused.

## Procedural sound engine

```dart
abstract interface class SoundEngine { Future<void> unlock(); void play(Sfx sfx); set muted(bool v); }
enum Sfx { whisper, chime, crackle }
```

- `vesper_core/src/audio/synth.dart` (pure Dart) generates Float32 PCM at 44.1 kHz:
  - **whisper**: white noise → a band-pass sweeping 2.5→1.2 kHz, attack 30 ms, decay
    350 ms, −24 dBFS.
  - **chime**: two sines (1,318 Hz and 1,975 Hz, detuned +3 cents) with an exponential
    decay τ = 0.35 s and a soft 2 ms attack, −20 dBFS.
  - **crackle**: Poisson-distributed impulses (λ = 40/s) through a 1.5–4 kHz band-pass,
    plus a 120 ms low hiss, 900 ms total, −22 dBFS.
- `WebSoundEngine`: `AudioContext` through `package:web`. PCM goes into `AudioBuffer`s
  at unlock. `play` creates a `BufferSource` → `GainNode` → destination.
- `MobileSoundEngine`: PCM encoded to WAV bytes once, then played with `just_audio` from
  an in-memory `StreamAudioSource` (low-latency pool of 2 players per sound).
- Property tests: peak ≤ −18 dBFS, length ≤ 1.2 s, no NaN, and deterministic output for
  a seed.

## Polish passes

- **Accessibility**: `meetsGuideline(textContrastGuideline / androidTapTargetGuideline /
  labeledTapTargetGuideline)` in widget tests for each screen. `Semantics` labels on
  badges, chips, the planchette (announces "3 matches found"), the EVP (announces
  duration and position), and Astral Sea nodes (accessible list fallback toggle).
- **Reduced motion**: a matrix test renders each mechanic with
  `MediaQuery(disableAnimations: true)` and asserts static-state widgets are present.
- **Performance**: a `flutter drive --profile` scroll benchmark on web (Chrome) records
  frame timings to `docs/evidence/perf/`. Fixes are prioritized by worst-frame
  contributor. Shader warm-up runs at startup, and the Astral Sea uses `Picture`
  caching.
- **Load time**: deferred imports for the Astral Sea and the Grimoire, fonts subset to
  Latin, the seed vault media lazy-loaded (thumbnails first), and the `flutter.js`
  loader with a themed HTML splash (`#0A0B0E` + the Vesper wordmark), so there's no
  white flash.
- **First run**: `WelcomeStrip` (persisted dismissal) plus suggestion chips wired to
  search ("that dark purple website"), `openCard(expiringSeedId)` and `/astral`. Seed
  ordering guarantees the first-viewport mix in Requirement 4.2.
- **New-user review**: spawn the `vesper-first-run-judge` agent (no builder context)
  against the live URL. Its top-3 fixes become tasks before the video is recorded.

## Vault export and insights import

- Export: `VaultSnapshot.toJson()` + a media zip (`archive` package) → web download or
  mobile share sheet.
- `contracts/insights.schema.json`:
  `{source: "vesper-crew", generatedAt, vaultVersion, threads[], contradictions[],
  dossierTraits[], serendipity?, echoes[]}`.
- `InsightsImporter`: schema validation, unknown-ID skip, apply through `ThreadWeaver`,
  `DossierBuilder` and `NotificationScheduler`. It reports "Imported 12 threads, 1
  contradiction, 4 dossier traits."

## `vesper-crew` Kiro Crew App (separate repo)

```
vesper-crew/
  app.json                      # manifest
  agents/
    vesper-conductor.json       # orchestrates a séance run; tools: vesper-vault MCP, spawn_run, send_message
    vesper-archivist.json  vesper-seer.json  vesper-medium.json
    vesper-chronomancer.json    vesper-oracle.json
  agents/prompts/*.md           # GENERATED from vesper/crew/agents (do not edit)
  schemas/*.json                # GENERATED from vesper/crew/schemas
  skills/
    vesper-digest/SKILL.md            # digest one capture or a folder of captures with the crew
    vesper-midnight-seance/SKILL.md   # the nightly SOP the cron follows
    vesper-seed-vault/SKILL.md        # rebuild Vesper's Guest Vault from source YAML
  mcp/                          # vesper-vault server (Dart) + write tools, or prebuilt binaries per OS
  scripts/sync-from-vesper.mjs  # copies crew/ from a vesper checkout and records the source commit
  README.md  LICENSE  docs/architecture.svg  docs/sample-run.md
```

Manifest outline, following the shipped apps' `app.json` shape:

```json
{
  "name": "vesper-crew", "version": "1.0.0", "displayName": "Vesper Séance Crew",
  "description": "The multi-agent digestion crew behind Vesper: …",
  "agents": ["agents/vesper-conductor.json", "agents/vesper-archivist.json", "…"],
  "skills": ["skills/vesper-digest", "skills/vesper-midnight-seance", "skills/vesper-seed-vault"],
  "mcpServers": { "vesper-vault": { "command": "dart", "args": ["run", "mcp/bin/vesper_vault_mcp.dart"],
                  "autoApprove": ["vault_stats", "list_cards", "get_card", "validate_vault"] } },
  "crons": [{ "name": "midnight-seance", "cron_expr": "30 2 * * *", "silent": true,
              "persistent_session": false, "enabled": false,
              "message": "Follow skills/vesper-midnight-seance/SKILL.md …" }],
  "permissions": { "cron": true, "storage": true, "mcpTools": ["send_message", "spawn_run"] },
  "dependencies": { "optionalCommands": ["dart"] }
}
```

- Before writing it, read the App Kit `manifest-reference.md` and `publishing-guide.md`
  from the KiroCrew repo. GitHub raw content resets on the dev network, so clone the
  repo with `git clone --filter=blob:none` instead. Adjust the field names to the
  current schema.
- **Midnight Séance SOP**: the Conductor loads the export via `vesper-vault` and fans
  out Oracle-style passes with `spawn_run`, one per cluster batch (bounded at 4). Each
  pass returns proposals through the `propose_*` tools. The Conductor merges them,
  calls `write_insights`, then `send_message` with a 3-line digest (new threads, the
  contradiction found, tomorrow's serendipity pair).
- Model calls inside Kiro Crew use the user's own Kiro Crew models, not Bedrock, so the
  app needs no AWS setup.
- The Vesper repo keeps `crew/` canonical. A `crew-sync` CI job in `vesper-crew` fails if
  the generated files' recorded source commit is older than the newest
  `vesper/crew/` change on `main`.

## Documentation and presentation assets

- README hero: a GIF of capture → digestion → planchette at 1280×720 (`browser-recording`).
- Video plan (2:50 target):

| Time | Beat |
|---|---|
| 0:00–0:15 | The problem: WhatsApp self-chat chaos |
| 0:15–0:45 | Capture: text, screenshot, voice, Brain Dump |
| 0:45–1:15 | Mist, lantern, embers and the ash dissolve |
| 1:15–1:50 | Search: planchette, cited answer, audio jump, color/mood |
| 1:50–2:15 | Contradiction, Astral Sea, dossier |
| 2:15–2:35 | Grimoire and micro-steps on the Android APK |
| 2:35–2:50 | Kiro: specs, hooks, PBT and the Kiro Crew montage |

  Narration is in English with burned-in captions. There's no music, or only the app's
  own procedural sounds.
- Blog: about 1,200 words. "Building a haunted memory vault with spec-driven
  development" with sections for specs → tasks, steering, hooks catching real bugs, PBT
  counterexamples, the Séance Crew, and lessons learned. The Kiroween 2026 statement goes
  in the first paragraph.

## Testing strategy

- CI itself is the test: a dry-run `workflow_dispatch` on `develop` validates the deploy
  with a staging prefix (`s3://…/staging/`).
- Sound: synth property tests.
- Insights: importer tests with unknown IDs, a duplicate thread (deduped by
  `ThreadGraph`), and an invalid schema.
- `vesper-crew`: a fixture vault export plus a scripted séance run in CI with a stub
  model (`kirocrew` scripted test model, if available) that checks that the insights
  file validates.
