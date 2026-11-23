# Design Document — 01 Foundation

## Overview

Foundation sets up five layers. Each one depends only on the layers below it:

```
app/ (Flutter UI)                 features/*, fx/*, app/ shell, theme/
  └─ app/lib/data (repositories)  Drift DB, media store, seed importer, outbox (spec 02)
      └─ packages/vesper_core     models, decay, expiry, graph, reducers, scoring (pure Dart)
          └─ contracts/           JSON Schemas + fixtures (wire format source of truth)
tools/vesper_vault_mcp            reuses vesper_core, reads vault JSON
```

`vesper_core` has no Flutter dependency, so PBT runs under plain `dart test` in seconds,
and the MCP server reuses the exact same logic.

## Architecture decisions

| Decision | Choice | Why | Rejected |
|---|---|---|---|
| State management | Riverpod 3 with code generation | Compile-safe providers, easy overrides in tests, async-first | Bloc (more boilerplate), Provider (weaker async story) |
| Local storage | Drift on SQLite (WASM on web) | One SQL schema on every platform, FTS5, migrations, reactive queries | Isar (maintenance risk), Hive (no FTS or relations) |
| Vector search | Brute-force cosine over 512-d float32 embeddings in memory | 1,000 × 512 multiply-adds take under 5 ms, no extension needed | sqlite-vss (no reliable web build) |
| Models | freezed + json_serializable in `vesper_core` | Immutable value equality for PBT, generated JSON | Hand-written (error-prone) |
| Time | `package:clock` injected everywhere | PBT drives arbitrary clocks | `DateTime.now()` calls |
| Routing | go_router with `StatefulShellRoute.indexedStack` | Keeps each section's state, deep links on web | Navigator 1 |
| Effects | `FragmentProgram` shaders + `CustomPainter`, one ambient ticker | Runs on Impeller and web, cheap, testable fallbacks | Rive/Lottie assets (licensing, weight) |

## Components and interfaces

### `packages/vesper_core`

```
lib/
  vesper_core.dart                 # barrel export
  src/model/                       # MemoryCard, RawInput, Digestion, ContextStamp, MoodProfile,
                                   # VisualMetadata, TranscriptSegment, StructuredTable,
                                   # MemoryThread, ActionItem, MicroStep, PersonDossier,
                                   # NotificationEvent  (freezed + json)
  src/decay/decay.dart             # prominence(), textAlphaFor(), contrastRatio()
  src/expiry/expiry.dart           # ExpiryPolicy: dueForDissolve(), isPermanent()
  src/graph/thread_graph.dart      # ThreadGraph: add/remove edges, invariants (spec 04)
  src/tasks/task_reducer.dart      # ActionItem command reducer (spec 05)
  src/slicing/brain_dump.dart      # slice snapping/clamping (spec 02)
  src/time/temporal.dart           # relative date resolution (spec 02/05)
  src/schedule/micro_steps.dart    # slot finder (spec 05)
  src/search/scoring.dart          # RRF fusion, highlight spans (spec 04)
  src/color/color_match.dart       # CIEDE2000, color-name lexicon (spec 04)
  src/vault/vault_snapshot.dart    # whole-vault JSON (seed, MCP, export)
test/
  support/arbitraries.dart         # kiri_check generators
  contract/                        # schema fixture tests
  *_pbt_test.dart                  # property suites (tag: pbt)
```

Foundation implements `model/`, `decay/`, `expiry/` and `vault/`. Later specs fill in the
other folders.

### Decay engine

The implementation lives in `vesper_core/lib/src/decay/decay.dart` (`Decay.forAge`,
`Decay.prominence`, `Decay.textAlphaFor`, `Decay.renderedContrast`), with time from the
injected `clock` and `max(0.0, ...)` for the future-timestamp clamp.

```dart
// roleFloor: primary 0.55, secondary 0.85, accent 1.0
double textAlphaFor(TextRole role, double prominence) => max(prominence, roleFloor[role]!);
// The text sits on surface under the mist veil (max 4% alpha in the text area).
double renderedContrast(text, role, surface, p) =>
    contrastRatio(blend(text, bg, textAlphaFor(role, p)), bg = blend(mist, surface, veilAlpha(p)));
```

The curve is piecewise linear and continuous. Clock skew where `lastInteractedAt` is in
the future clamps to fresh.

**Floors measured during task 3.1 (Nov 23), re-verified on the approved warm palette.**
The first design (secondary floor 0.80) ignored the mist veil under the text. With a 10%
veil, secondary text fell to 4.09:1, so the veil under the text area is capped at 4%
(denser mist only in margins and corners, which hold no text) and the secondary floor is
0.85. With the approved palette the worst case across every allowed pairing is **4.63:1**
(`textStrong` on the decay surface at prominence 0.45). Accent text (`accentText`
`#D46A5A`: countdowns, active labels) **never decays** (floor 1.0). The raw terracotta
`#C45D4D` is 4.47:1 on `surface`, so it is used for fills, icons and rules only. The
Capture button uses the deeper `accentFill` `#B4503F` with a white `onAccentFill` label (5.05:1), because white on the raw terracotta measures only 4.19:1. Decayed cards render on `surface`. The
palette values themselves live in `vesper_core/lib/src/design/tokens.dart` so the PBT
checks the exact numbers the theme uses; a token change that breaks a floor fails CI.

### Storage (`app/lib/data`)

Drift tables, with JSON columns for nested value objects that are never queried:

| Table | Key columns |
|---|---|
| `cards` | `id` PK, `created_at`, `last_interacted_at`, `is_pinned`, `expires_at` (nullable, indexed), `digestion_status`, `digestion_mode`, `headline`, `summary`, `modalities` (bitmask), `context_stamp_json`, `mood_json`, `visual_json`, `table_json`, `transcript_json`, `ocr_text`, `brain_dump_parent_id`, `entities_json`, `tags_json` |
| `raw_inputs` | `id`, `card_id` FK, `kind` (text/audio/image/url/file), `text`, `media_id`, `duration_ms`, `source_url`, `order` |
| `media` | `id`, `mime`, `bytes` (web) or `path` (mobile), `sha256`, `width`, `height` |
| `embeddings` | `card_id` PK, `model`, `dims`, `vector` (Float32 blob) |
| `threads` | `id`, `a_id`, `b_id` (a < b), `type`, `explanation`, `confidence`, unique (`a_id`, `b_id`, `type`) |
| `action_items` | per SRS §6.1 plus `updated_at`, `origin` |
| `micro_steps` | `id`, `action_item_id`, `title`, `minutes`, `slot_start`, `completed` |
| `dossiers`, `dossier_mentions` | per SRS §6.1 |
| `notifications` | per SRS §6.1 |
| `cards_fts` | Self-contained FTS5 table (`card_id UNINDEXED`, headline, body, transcript, ocr, snapshot, tags, entities, stamp; `unicode61 remove_diacritics 2`) written by the repository in the card's transaction |
| `settings` | key/value (audio, reduced motion, seed version, last serendipity date) |

**As built (task 4.1).** `cards` keeps queried fields as columns (`expires_at`,
`last_interacted_at`, `is_pinned`, status, headline, modalities, Brain Dump parent) and
stores the remaining derived value objects in one JSON `derived` column. Instants are
UTC microseconds (`UtcMicrosConverter`), so ordering is exact. Every dependent table
references its card with `ON DELETE CASCADE` and `PRAGMA foreign_keys = ON` runs before
open, so deleting a card removes its raw inputs, threads, embedding, action items,
micro-steps, notifications and dossier mentions in one statement. `cards_fts` is a
regular FTS5 table instead of external content: a card's text spans `cards`,
`raw_inputs` and JSON, which triggers cannot assemble cleanly, and keeping content is
what lets `snippet()`/`highlight()` show match spans (spec 04). `threads` also records
`source_card_id` (the side the thread was discovered from) with
`CHECK (source_card_id IN (a_id, b_id))`.

Threads are stored once per unordered pair (`a_id < b_id`). The "bidirectional" view is a
query, which makes duplicates and asymmetry impossible by construction.

`CardRepository.deleteExpiredCard(id, now)` runs in one transaction. It loads the card,
asserts `expiresAt != null && expiresAt <= now` via `ExpiryPolicy` (otherwise it throws
`PermanentCardDeletionError` or `CardNotExpiredError`), deletes the card's search row and
the card (raw inputs, threads, embedding, action items, micro-steps, notifications and
dossier mentions follow by cascade), then removes media no raw input references. A
second call returns false. Nothing else in `lib/` may delete from `cards`:
`test/data/deletion_guard_test.dart` scans the source to enforce that.

Web: `drift_flutter`'s `driftDatabase(web: DriftWebOptions(sqlite3Wasm: ..., driftWorker: ...))`
with `sqlite3.wasm` and `drift_worker.js` shipped in `web/`. FTS5 is included in the
sqlite3 WASM build.

**Spike result (task 1.6, Nov 23, 2026).** `app/spikes/fts5_spike.dart` built with
`flutter build web --wasm` (drift 2.35.4, `sqlite3.wasm` + `drift_worker.js` from the
matching drift release, SQLite 3.54.1) and driven headless by `app/spikes/run_spike.dart`.
An FTS5 table, a prefix `MATCH`, `bm25()` and `snippet()` all worked everywhere:

| Browser | No isolation headers | With COOP/COEP |
|---|---|---|
| Chrome 158 | ✅ FTS5, `sharedIndexedDb` | ✅ FTS5, `opfsLocks` |
| Edge 157 | ✅ FTS5, `sharedIndexedDb` | ✅ FTS5, `opfsLocks` |
| Firefox | ✅ FTS5, `opfsShared` | ✅ FTS5, `opfsShared` |

Decision: FTS5 is safe to depend on. Hosting (spec 06) sends
`Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: credentialless`
so Chromium gets OPFS (faster, durable). `credentialless` rather than `require-corp`,
so that archived link favicons and preview images from other origins still load; the
Archivist also caches preview images in our media bucket. Without the headers the app
still works on IndexedDB.

### Theme (`app/lib/theme`)

The look is the approved "midnight archival desk" (`design-system.md`, reference screens
in `docs/design-reference/`). It replaces the first design's Victorian/teal/amber theme.

- `VesperPalette` (in `vesper_core`) holds the ARGB values; `VesperColors` wraps them.
  `VesperTokens extends ThemeExtension` exposes semantic roles (`surface`, `elevated`,
  `hairline`, `textPrimary`, `textStrong`, `textSecondary`, `accent`, `accentText`,
  `accentFill`, `onAccentFill`, `mist`). There is exactly one accent hue.
- `VesperTypography`: Source Serif 4 (hero 36, wordmark 20, card title 20, drawer title
  24; Medium for hero, card and drawer titles) and Inter (body 14 and 16, controls 14, timestamps 12 with tabular figures). No
  monospace. `VesperMetrics` holds spacing, radii, pane widths and motion durations.
- `VesperIcons` is the only importer of `lucide_icons_flutter` (weight 300, 1.5 px).
- `NoiseBackground` is a `CustomPainter` that tiles a 128 px grain at 2% in alabaster.
- `app/test/theme/design_rules_test.dart` scans `lib/` and fails on emojis, middots,
  `toUpperCase`, monospace or retired fonts, raw color literals, shadows, gradients
  outside `lib/fx/`, Material icons and colored card borders.

### App shell (`app/lib/app`)

- `Breakpoint.of(context)` → `compact | medium | expanded | large`.
- `VesperShell` wraps `StatefulShellRoute` branches: `/stream`, `/grimoire`, `/astral`,
  `/dossiers`, plus `/settings` and `/card/:id` (the drawer on wide layouts, a route on
  compact).
- `ShortcutsScope` binds `Ctrl/Cmd+K` (Summon), `/`, `N`, `Esc`, and `G` then a letter.
- `motionPolicyProvider` combines `MediaQuery.disableAnimations` with the user toggle.

### Effects infrastructure (`app/lib/fx`)

- `AmbientClock`: one `Ticker` exposed as a `ValueListenable<Duration>`. It's paused by
  `AppLifecycleListener` and, on web, `document.visibilitychange`.
- `ShaderCache.load('mist')` → `FragmentProgram?` (null → fallback painter).
- `MistVeil(prominence)` sits in a stack behind the card text: the veil, corner frost
  strokes and border alpha. **One `FragmentShader` instance is cached and shared by all
  cards**; each card's painter sets the uniforms right before its own draw, inside a
  `RepaintBoundary` per card, so there is no per-card shader allocation (task 8.6 checks
  the 55 FPS budget). `LanternLayer` tracks the pointer in a `MouseRegion` at stream
  level and passes the lantern position to visible cards through an `InheritedNotifier`.
  The lantern is a faint alabaster light (6%), the only gradient besides mist.
- `mist.frag` uniforms: `uSize`, `uTime`, `uIntensity` (= 1 − prominence), `uLantern`
  (xy, local), `uLanternRadius`. 3-octave value-noise fBm, under 40 ALU ops.

### Guest Vault

- Source: `crew/seed/guest_vault.source.yaml` (human-authored captures with
  `ageDays`), digested by the Séance Crew into `app/assets/seed/guest_vault.json`
  (spec 02, task 7). Until the crew exists, foundation ships a hand-digested v0 with the
  same schema.
- Media: voice notes recorded by the developer or synthesized; screenshots rendered
  from our own HTML/SVG mockups.
- Importer: reads the snapshot, shifts every timestamp by `now − snapshot.generatedAt`
  (keeping relative ages), and sets the expiring note's `expiresAt = now + 8 min`.

### vesper-vault MCP server

- Package `tools/vesper_vault_mcp` uses `dart_mcp` (server side) and `vesper_core`.
- Tools (all read-only) are listed in Requirement 9. `validate_vault` checks the schema
  plus invariants: no self-threads, no duplicate edges, slices in bounds, and expiry
  sanity. It returns violations as structured JSON.

## Correctness Properties (master PBT plan)

| # | Property | Owner spec | Generator highlights |
|---|---|---|---|
| P1 | **Decay monotonicity, bounds and pin immunity**: for all `t1 ≤ t2`, `prominence(t2) ≤ prominence(t1)`; prominence ∈ [0.45, 1]; pinned ⇒ 1.0; age ≤ 3 d ⇒ 1.0 | 01 | ages from −10 d to 3 y, including exact knots 3, 4 and 14 |
| P2 | **Contrast floor**: for every allowed text token x surface x prominence, `contrastRatio` of the rendered text is >= 4.5 on the decay surface, every pairing at full prominence, and the label on the terracotta fill | 01 | prominence in [0, 1] continuous |
| P3 | **Expiry safety (stateful)**: commands {advanceClock(±), setExpiry, clearExpiry, pin, edit, runSweep}; a permanent card is never deleted; an expired card is deleted exactly once along with its dependents | 01 (policy) / 03 (sweeper) | clock jumps backwards and forwards, equal timestamps |
| P4 | **Brain Dump integrity**: `0 ≤ start < end ≤ total`, sorted, non-overlapping, word-aligned after snapping | 02 | random word timings and model boundaries (including out of range and unsorted) |
| P5 | **Task sync convergence**: card-chip and Grimoire command streams reduce to the same state; idempotent; snooze strictly increases `dueDate` | 05 | interleavings from two "UIs" |
| P6 | **Thread graph**: no self-links, no duplicates, symmetric view, no dangling edges after deletes | 04 | random insert/delete sequences, duplicate proposals |
| P7 | **Temporal resolution**: result ≥ capture date, correct weekday, independent of time of day | 02 / 05 | phrases × capture instants × timezones, including DST |
| P8 | **Micro-step placement**: 3–5 steps, 10 min, inside working hours, no overlap | 05 | random busy calendars |
| P9 | **Serialization round-trip + fixtures validate** | 01 | arbitrary entities |
| P10 | **Search scoring**: fused ∈ [0, 1], insertion-order independent, exact keyword hit included; **citation integrity** | 04 | random corpora and queries |

Each property lives in `packages/vesper_core/test/<area>_pbt_test.dart`, runs 300 times
in CI, and keeps shrunk counterexamples as regression tests.

## Error handling

- DB open failure on web (no OPFS) → fall back to IndexedDB storage. If that fails too,
  run in-memory with a non-blocking banner ("Your vault isn't being saved in this
  browser").
- Seed import failure → the app still opens on an empty stream with a retry action.
  It's logged once and never crashes.
- Shader failure → fallback painter, logged once.

## Testing strategy

- `vesper_core`: PBT P1, P2, P3 (policy level) and P9 in this spec, plus unit tests for
  knots.
- App: widget tests for the shell at the three reference sizes and for the misted card
  (prominence → layer opacities), a golden for the stream at 1280×720, a repository test
  for the deletion guard, and a seed importer rebase test.
- MCP: an integration test that starts the server in-process and calls each tool.

## Phase 1 implementation notes

Where the build differs from the plan above, and what was measured.

- **State management:** hand-written Riverpod 3 providers, no `riverpod_generator`
  (keeps `build_runner` light on a tight machine).
- **Guest Vault source:** authored as typed Dart (`packages/vesper_core/tool/seed/`), not
  YAML, with a deterministic generator and a test that fails when the committed JSON is
  stale (`crew/seed/README.md`). `SeedImporter` never deletes: "Reset Guest Vault" writes the
  seed back over its own ids and leaves memories the user wrote untouched (GR-03).
- **Embeddings v0:** `HashEmbedding`, a 256-d hashed bag of words in `vesper_core`.
- **`VaultInvariants`** in `vesper_core` holds the rules JSON Schema cannot express; the
  vesper-vault server's `validate_vault` and the seed tests share it.
- **Drawer on first sight:** the desktop drawer opens on the newest permanent memory, never
  on a note that is about to fade away.

### Performance (task 8.6): measured, target not verified

200 cards scrolled in the wasm release build under headless Chrome with software
rasterization: **about 35 FPS at 1280x720** (median frame 10 ms, 90% of frames within
16.7 ms) against **about 43 FPS for a plain 200-box list on the same host**, so the host
caps the measurement below 55. The 55 FPS budget (NFR-03) therefore still needs a run on a
real GPU. Full table, method, commands and the two experiments that changed nothing:
`docs/evidence/phase1/PERF.md`.
