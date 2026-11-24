---
inclusion: always
---

# Repository Structure & Conventions

```
vesper/
├── .kiro/                    # steering, specs, hooks, agents, settings (ALWAYS tracked)
├── app/                      # Flutter app (web + android + ios)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/              # router, shell, breakpoints, keyboard shortcuts
│   │   ├── theme/            # design tokens, typography, ThemeData — the ONLY place for raw colors
│   │   ├── data/             # drift database, DAOs, repositories, outbox, seed vault loader
│   │   ├── services/         # api client, recorder, player, location/weather, notifications, sound
│   │   ├── features/
│   │   │   ├── capture/      # capture bar / dock, combo drops, brain dump
│   │   │   ├── stream/       # index card stream, card widget, inspection drawer
│   │   │   ├── search/       # search bar, planchette, astral threads, answer card
│   │   │   ├── grimoire/     # calendar, to-dos, micro-steps
│   │   │   ├── astral_sea/   # spatial memory map
│   │   │   ├── dossiers/     # people dossiers
│   │   │   ├── notifications/
│   │   │   └── settings/     # audio, reduced motion, demo controls
│   │   └── fx/               # mist, lantern, embers, ash, phantom, EVP painters + shader loaders
│   ├── shaders/              # *.frag (GLSL, FragmentProgram)
│   ├── assets/               # fonts (+ OFL licenses), seed vault JSON, demo media
│   └── test/                 # widget + golden tests
├── packages/vesper_core/     # pure Dart domain + PBT suites (no Flutter)
├── tools/vesper_vault_mcp/   # Dart MCP server (dart_mcp) for vault inspection
├── backend/                  # AWS CDK + Lambda (TypeScript)
├── crew/                     # Séance Crew: agent prompts, output schemas, fixtures, evals
├── contracts/                # JSON Schemas — single source of truth for the wire format
├── tool/hooks/               # dependency-free Dart scripts run by .kiro/hooks
├── docs/                     # write-up, friction log, demo script, blog draft, asset licenses
└── .github/workflows/        # CI: analyze, test, build web/apk/ios, deploy, release
```

## Naming

- Dart: `snake_case.dart` files, `UpperCamelCase` types, `lowerCamelCase` members.
  One public widget per file in `features/`.
- Feature folders follow `presentation/`, `application/` (providers/controllers) and
  `domain/` (feature-specific models) when they grow past ~5 files.
- TypeScript: `kebab-case.ts` files, one Lambda handler per file in `backend/src/handlers/`.
- Crew agents: `crew/agents/<agent>.md` (prompt) + `crew/schemas/<agent>.output.schema.json`.

## Spooky naming in the UI, plain naming in code

UI copy uses the themed names (Temporal Grimoire, Astral Sea, Divining…). Code uses
plain names (`GrimoireScreen` is fine, but domain types are `ActionItem`,
`MemoryThread`, `PersonDossier` exactly as in SRS §6).
