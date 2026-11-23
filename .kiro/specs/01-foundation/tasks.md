# Implementation Plan — 01 Foundation

Target window: **Nov 23 – Nov 25, 2026**. Each top-level task ends with a commit pushed
to `develop`. Sub-tasks are sized for 30–90 minutes.

- [x] 1. Scaffold the monorepo and quality gates
  - [x] 1.1 Create the Flutter app in `app/` (`flutter create --platforms=web,android,ios --org dev.vesper app`), strip the counter demo, and set the app name to "Vesper"
    - _Requirements: 1.1_
  - [x] 1.2 Create `packages/vesper_core` (pure Dart) and `tools/vesper_vault_mcp` (Dart CLI) with path dependencies on `vesper_core`
    - _Requirements: 1.1, 9.1_
  - [x] 1.3 Add a shared strict `analysis_options.yaml` (flutter_lints/lints + strict-casts/inference/raw-types) to every package. `dart analyze --fatal-infos` passes everywhere.
    - _Requirements: 1.2_
  - [x] 1.4 Add `.env.example`, extend `.gitignore` (`node_modules/`, `cdk.out/`, `coverage/`, `*.keystore`, `key.properties`) without touching `.kiro`, and add `docs/ASSET_LICENSES.md`
    - _Requirements: 1.3, 1.4, 6.6_
  - [x] 1.5 Add `.github/workflows/ci.yml`: analyze, `vesper_core` tests (KIRI_RUNS=300), app widget tests, and `flutter build web --wasm` on push to `develop` and on PRs
    - _Requirements: 1.5_
  - [x] 1.6 Spike: confirm Drift + sqlite3 WASM with FTS5 runs on Chrome, Edge and Firefox (`flutter run -d chrome`), and record the result in `design.md`
    - _Requirements: 3.1, 3.2_

- [x] 2. Contracts and domain models
  - [x] 2.1 Write JSON Schemas in `contracts/` for MemoryCard (with RawInput, Digestion, ContextStamp, MoodProfile, VisualMetadata, TranscriptSegment, StructuredTable), MemoryThread, ActionItem (with MicroStep), PersonDossier, NotificationEvent, DigestRequest and DigestResult
    - _Requirements: 2.1, 2.4, 2.5_
  - [x] 2.2 Add `contracts/fixtures/valid/*.json` and `invalid/*.json`, with one edge case per rule
    - _Requirements: 2.3_
  - [x] 2.3 Implement the freezed + json_serializable models in `vesper_core/lib/src/model/`, plus `VaultSnapshot`
    - _Requirements: 2.2, 2.4, 2.5_
  - [x] 2.4 Contract tests: validate every fixture with a JSON Schema validator, and parse valid fixtures into models
    - _Requirements: 2.3_
  - [x] 2.5 PBT **P9**: arbitraries for every entity, and `property: json round-trip is lossless`
    - _Requirements: 2.2_

- [x] 3. Decay and expiry policy in `vesper_core`
  - [x] 3.1 Implement `prominence()`, `TextRole`, `textAlphaFor()` and `contrastRatio()` with `Clock` injection
    - _Requirements: 7.1, 7.2, 7.3_
  - [x] 3.2 PBT **P1**: monotonicity, bounds [0.45, 1], pin immunity, fresh window, continuity at the knots, future timestamps clamped
    - _Requirements: 7.1, 7.2_
  - [x] 3.3 PBT **P2**: contrast ≥ 4.5:1 for every token × surface × role across prominence ∈ [0, 1] (decay confined to the `surface` token; every other pairing checked at full prominence)
    - _Requirements: 4.4, 7.3_
  - [x] 3.4 Implement `ExpiryPolicy` (`isPermanent`, `dueForDissolve(card, now)`) and PBT **P3a**: under arbitrary clock sequences, permanent cards are never due, and due ⇔ `expiresAt <= now`
    - _Requirements: 3.5_

- [x] 4. Local storage
  - [x] 4.1 Drift schema for every table in `design.md` §Storage, with the FTS5 index (self-contained, see design) and cascading foreign keys
    - _Requirements: 3.1, 3.2_
  - [x] 4.2 Platform connection: native on mobile, WASM + worker on web with the IndexedDB fallback and the in-memory fallback reported through `storageBackend` (the shell shows the banner, task 6.4). `sqlite3.wasm` and `drift_worker.js` ship in `app/web/`.
    - _Requirements: 3.1_
  - [x] 4.3 `MediaStore` (filesystem on mobile, blob table on web) with sha256 dedupe and a byte-exact read-back test
    - _Requirements: 3.4_
  - [x] 4.4 `CardRepository` with reactive stream queries, `touch(id)` (updates `lastInteractedAt`) and the single guarded `deleteExpiredCard(id, now)`, plus a test that greps the source for any other card deletion
    - _Requirements: 3.3, 3.5, 7.7_
  - [x] 4.5 Migration scaffolding (schema v1 snapshot in `app/drift_schemas/`, generated `SchemaVerifier` helpers) and a test that opens a v1 database
    - _Requirements: 3.6_
  - [x] 4.6 Benchmark test: inserting into a 1,000-card vault takes under 50 ms (p95). Measured Nov 23 on a file-backed DB (Windows dev laptop): p50 11.6 ms, p95 12.9 ms
    - _Requirements: 3.3_

- [ ] 5. Design system and theme (re-done Nov 23 after the user rejected the first three mockups and approved the reference screens in `docs/design-reference/`)
  - [x] 5.1 Bundle Source Serif 4 and Inter (TTF + OFL.txt) from their official releases, add `lucide_icons_flutter` (1.5 px weight) behind `VesperIcons`, remove Newsreader and JetBrains Mono, declare the fonts in `pubspec.yaml`, and record everything in `ASSET_LICENSES.md`
    - _Requirements: 4.2, 4.3_
  - [x] 5.2 Palette in `vesper_core` (`VesperPalette`, one terracotta accent), `VesperColors` / `VesperTokens`, `VesperTypography` (serif + sans, tabular figures), `VesperMetrics` and `ThemeData`; rewrite the steering docs (`design-system.md`, `ux-guardrails.md`, `responsive.md`)
    - _Requirements: 4.1, 4.4_
  - [x] 5.3 `NoiseBackground` painter at 2% intensity, tinted warm
    - _Requirements: 4.6_
  - [x] 5.4 Tests: every text token / surface pair and the Capture label pass 4.5:1, the PBT floors hold on the new palette, and `design_rules_test.dart` blocks emojis, middots, all-caps labels, monospace, raw colors, shadows, stray gradients and colored card borders
    - _Requirements: 4.1, 4.2, 4.3, 4.5_
  - [ ] 5.5 **Replace the three old mockups with one HTML file, `docs/mockups/vesper-refined.html`** (390 px and 1280 px), matching `docs/design-reference/`. **Stop for the user's visual confirmation before tasks 6 and 7.**
    - _Requirements: 4.1, 4.4_

- [x] 6. Responsive shell and navigation
  - [x] 6.1 `Breakpoint` enum and helper, and `VesperShell`: translucent bottom nav (compact), 72 dp icon rail (medium), 232 dp sidebar with the 2 dp terracotta indicator, `Recent` list and private-space footer plus the 340 dp detail drawer (expanded+), per `responsive.md`
    - _Requirements: 5.1, 5.2_
  - [x] 6.2 go_router `StatefulShellRoute` with Stream, Grimoire, Astral Sea, Dossiers and Settings, plus themed placeholders
    - _Requirements: 5.3_
  - [x] 6.3 `ShortcutsScope` (`Ctrl/Cmd+K`, `/`, `N`, `Esc`, `G`+letter) and a placeholder Summon palette with section jumps
    - _Requirements: 5.4_
  - [x] 6.4 Top bar (28 dp brand mark and serif wordmark, 32 dp outline Search and Settings buttons) with the audio and reduced-motion toggles in Settings, persisted in `settings`, and `motionPolicyProvider`
    - _Requirements: 5.5, 5.6_
  - [x] 6.5 Widget tests at 390×844, 1280×720 and 1440×900, each also at 1.3× text scale: no overflow, correct navigation type
    - _Requirements: 5.7_

- [ ] 7. Index Card (static) and stream
  - [ ] 7.1 `IndexCard` widget matching `docs/design-reference/`: 20/24 dp padding, hairline `rounded-xl`, serif title, 2-3 line excerpt, optional warm-stone bar waveform, quiet timestamp. No badges, no chip rows, no mono stamps; actions live in the drawer
    - _Requirements: 4.1, 4.3_
  - [ ] 7.2 `CaptureStream` with hero, three tabs (`Today`, `All memories`, `Pinned`), responsive columns (1 / 2 / 2 / 2), the inline capture card (mobile) and quick-capture bar (desktop), using lazy slivers and reading from `CardRepository`
    - _Requirements: 5.1_

- [ ] 8. Effects infrastructure, mist and lantern
  - [ ] 8.1 `AmbientClock` (single ticker, lifecycle and visibility pause)
    - _Requirements: 8.1_
  - [ ] 8.2 `ShaderCache` with the fallback path, and `shaders/mist.frag`
    - _Requirements: 8.2_
  - [ ] 8.3 `MistVeil` (veil, corner frost strokes, border alpha) driven by `prominence`, kept behind the text, text colors via `textAlphaFor`. **Share one cached `FragmentShader` across cards**: uniforms are updated per paint pass inside a single painter with a `RepaintBoundary` per card, never one shader instance per card
    - _Requirements: 7.3, 7.4_
  - [ ] 8.4 `LanternLayer` (pointer glow, hover/focus/search-hit restore within 120 ms) and the touch reading band + long press
    - _Requirements: 7.5, 7.6, 7.8_
  - [ ] 8.5 Reduced-motion static equivalents for mist and lantern
    - _Requirements: 8.3_
  - [ ] 8.6 Performance check: scroll 200 seeded cards on the web build at 1280×720 at ≥ 55 FPS (DevTools), with results noted in `design.md`
    - _Requirements: 8.4_

- [ ] 9. Guest Vault v0
  - [ ] 9.1 Author `crew/seed/guest_vault.source.yaml` with ≥ 24 captures covering every category in Requirement 6.2, written in English, using fictional people and no trademarks
    - _Requirements: 6.2, 6.6_
  - [ ] 9.2 Produce the hand-digested `app/assets/seed/guest_vault.json` v0 (spec 02 replaces it with crew output), plus original seed media (generated screenshots and voice clips)
    - _Requirements: 6.4, 6.6_
  - [ ] 9.3 `SeedImporter`: first-run import, timestamp rebasing, expiring note at now + 8 min, idempotent by seed version
    - _Requirements: 6.1, 6.3_
  - [ ] 9.4 Settings → "Reset Guest Vault" with confirmation
    - _Requirements: 6.5_
  - [ ] 9.5 Tests: rebase keeps relative ages, a second import is a no-op, and the importer survives corrupted JSON
    - _Requirements: 6.1, 6.3_

- [ ] 10. vesper-vault MCP server
  - [ ] 10.1 Implement the stdio server with `dart_mcp` and the six read-only tools on top of `vesper_core`
    - _Requirements: 9.1, 9.2, 9.3_
  - [ ] 10.2 In-process integration test calling every tool against the seed vault
    - _Requirements: 9.2_
  - [ ] 10.3 Enable `vesper-vault` in `.kiro/settings/mcp.json` and update `docs/KIRO_ECOSYSTEM.md`
    - _Requirements: 9.4_

- [ ] 11. Phase 1 checkpoint
  - [ ] 11.1 Full suite green (analyze, `vesper_core` PBT at 300 runs, widget tests), web build runs locally, screenshots at the 3 reference sizes in `docs/evidence/phase1/`
  - [ ] 11.2 Commit, push to `develop`, and ask the user to open the `develop → main` PR for the Phase 1 milestone
