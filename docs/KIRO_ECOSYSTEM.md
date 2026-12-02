# Built with Kiro — Ecosystem Inventory

Everything below is tracked in `/.kiro` (never gitignored, HACK-04) or listed with how
we used it. The `ecosystem-docs-sync` hook keeps this file current.

## Spec-driven development (`.kiro/specs/`)

| Spec | Covers |
|---|---|
| `01-foundation` | Domain model, `vesper_core`, local storage, design system, responsive shell, Guest Vault, PBT plan |
| `02-capture-digestion` | Single-doorway capture, combo drops, context stamp, Brain Dump, Séance Crew, AWS backend |
| `03-browse-triage` | Index cards, inspection drawer, action chips, Smart Expiry, pinning, mist / embers / ash / EVP |
| `04-retrieval-synthesis` | Hybrid search, mood and color search, planchette, cited answers, threads, Compile, contradictions, dossiers, Astral Sea, serendipity |
| `05-temporal-grimoire` | Calendar, living to-dos, one-tap overrides, micro-steps, notifications, Memory Echo |
| `06-release-demo` | CI/CD, live web deploy, APK release, procedural audio, polish, README, video, blog, `vesper-crew` repo |

Each spec has `requirements.md` (EARS, traced to SRS IDs), `design.md` and `tasks.md`.

## Steering docs (`.kiro/steering/`)

| File | Inclusion | Purpose |
|---|---|---|
| `product.md` | always | Vision, six phases, 11 innovations, exclusions, judge-first demo |
| `ux-guardrails.md` | always | GR-01..GR-06 translated into code rules |
| `kiroween-compliance.md` | always | HACK-01..07, asset licensing, bonus obligations, deadlines |
| `git-workflow.md` | always | develop/main branching, commit-and-push cadence |
| `tech.md` | always | Stack, approved packages, strict analysis |
| `structure.md` | always | Repository layout and naming |
| `security.md` | always | Secrets, SSRF, sanitization, quotas, privacy |
| `design-system.md` | `app/**` | Tokens with measured contrast, typography, motion, the six spooky mechanics |
| `responsive.md` | `app/lib/**` | Breakpoints, input modes, keyboard shortcuts |
| `testing-pbt.md` | packages / tests | Test layers and the 10 PBT invariants |
| `crew-pipeline.md` | backend / crew / contracts | Séance Crew agents, DAG, validation, fallback |
| `srs.md` | manual (`#srs`) | Pulls in the full SRS |

## Agent hooks (`.kiro/hooks/`)

| File | Trigger | Action |
|---|---|---|
| `dart-quality.json` | PostFileSave `*.dart` | `dart format` check + `dart analyze --fatal-infos`; design-token guard on `app/lib` |
| `pbt-on-core-edit.json` | PostFileSave `packages/vesper_core/**` | Runs the `kiri_check` PBT suites |
| `contract-sync.json` | PostFileSave `contracts/*.schema.json` | Agent syncs Dart models, zod schemas, crew schemas and fixtures |
| `compliance-guards.json` | PostFileSave / PreToolUse shell | `.kiro` gitignore guard, secrets scan, blocks pushes to main and force pushes |
| `session-and-cadence.json` | SessionStart / Stop | Injects branch, deadline countdown and next task; nudges uncommitted work |
| `spec-and-docs-sync.json` | PostFileSave specs / ecosystem files | SRS traceability check; keeps this file and the README current |

Hook command scripts live in `tool/hooks/` as dependency-free Dart.

## Custom agents (`.kiro/agents/`)

| Agent | Role |
|---|---|
| `vesper-architect` | Spec-driven lead: requirements → design → tasks, scope and guardrail review |
| `vesper-ui-crafter` | Flutter UI and the six spooky mechanics at 60 FPS |
| `vesper-pbt-auditor` | Writes and hardens `kiri_check` invariant suites |
| `vesper-prompt-smith` | Owns the Séance Crew prompts, schemas and evals |
| `vesper-first-run-judge` | Read-only stranger usability review |

## MCP servers (`.kiro/settings/mcp.json`)

| Server | Purpose |
|---|---|
| `dart` (`dart mcp-server`) | Official Dart & Flutter MCP: analysis, format, tests, pub, hot reload, widget inspector |
| `aws-docs` (`awslabs.aws-documentation-mcp-server`) | Bedrock, Transcribe, CDK and Lambda documentation lookups |
| `vesper-vault` (ours, `tools/vesper_vault_mcp`) | Read-only, stdio, built on `dart_mcp` 0.5.2 and `vesper_core`. Six tools, all annotated read-only: `vault_stats`, `list_cards` (modality, age, pinned), `get_card`, `validate_vault` (JSON Schema plus `VaultInvariants`), `preview_decay`, `preview_expiry`. **Registered** in `.kiro/settings/mcp.json` and pointed at `app/assets/seed/guest_vault.json`; set `"disabled": false` to turn it on (the server is built and tested). Tested in process and as a real `dart run` stdio process. |

## Kiro Crew

| Item | How we used it |
|---|---|
| Kiro Crew orchestration | Parallel sub-agents for independent implementation tasks during the build |
| **Spec Builder** app | Enabled for in-app requirements → design → tasks iteration |
| **Design Critique** app | Enabled to critique screens, flows and the live URL before judging |
| `frontend-design-workflow` skill | Mockups before code, evidence capture, new-user review |
| `living-ui`, `web-verify`, `browser-recording`, `image-authoring` skills | Motion quality, screenshot and GIF evidence, original SVG assets |
| **`vesper-crew`** (separate repo) | Not shipped: spec 06 task 5 was dropped so the submission stays inside this repository. The crew definitions live in `crew/`. |

## Powers

| Power | Status |
|---|---|
| Figma | Optional. Installs from the Kiro IDE Powers panel with a Figma account. Design validation currently uses HTML mockups. |
