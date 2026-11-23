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

```dart
const freshDays = 3.0, kneeDays = 4.0, floorDays = 14.0;
const kneeProminence = 0.65, floorProminence = 0.45;

double prominence({required DateTime lastInteractedAt, required DateTime now, required bool isPinned}) {
  if (isPinned) return 1.0;
  final days = max(0, now.difference(lastInteractedAt).inSeconds / 86400.0); // future → fresh
  if (days <= freshDays) return 1.0;
  if (days <= kneeDays) return lerp(1.0, kneeProminence, (days - freshDays) / (kneeDays - freshDays));
  if (days <= floorDays) return lerp(kneeProminence, floorProminence, (days - kneeDays) / (floorDays - kneeDays));
  return floorProminence;
}

enum TextRole { primary, secondary, accent }
const roleFloor = {TextRole.primary: 0.55, TextRole.secondary: 0.80, TextRole.accent: 1.0};
double textAlphaFor(TextRole role, double prominence) => max(prominence, roleFloor[role]!);
```

The curve is piecewise linear and continuous. Clock skew where `lastInteractedAt` is in
the future clamps to fresh. `contrastRatio(fg, bg, alpha)` blends the foreground over the
background and applies the WCAG 2.x formula.

Floors were derived from measured blends on `surface` (`#13151C`): parchment at 0.55 is
5.29:1 and silverAsh at 0.80 is 4.56:1. Accent text (chips, deadlines, expiry
countdowns) **never decays** (floor 1.0). Crimson at 0.70 would be only about 2.9:1, and
urgency text must stay sharp anyway. On `elevated`, crimson text uses `crimsonText`.
The PBT re-derives every pair, so a token change that breaks a floor fails CI.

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
| `cards_fts` | FTS5 external-content table over the searchable text columns, kept in sync by triggers |
| `settings` | key/value (audio, reduced motion, seed version, last serendipity date) |

Threads are stored once per unordered pair (`a_id < b_id`). The "bidirectional" view is a
query, which makes duplicates and asymmetry impossible by construction.

`CardRepository.deleteExpiredCard(id, now)` runs in one transaction. It loads the card,
asserts `expiresAt != null && expiresAt <= now` (otherwise it throws
`PermanentCardDeletionError`), then deletes the card's raw inputs, media without other
references, embedding, threads, action items, micro-steps and dossier mentions, and
finally the card. Nothing else in the codebase may issue `DELETE FROM cards`. A unit
test greps the source to enforce that.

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

- `VesperColors` holds the constants. `VesperTokens extends ThemeExtension` exposes
  semantic roles (`cardSurface`, `textPrimary`, `threadGlow` and so on).
- `VesperTypography` builds `TextTheme` from the bundled fonts. `VesperMetrics` holds
  spacing, radii and durations.
- `NoiseBackground` is a `CustomPainter` (or tiny shader) that draws 2% stone noise.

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
- `MistVeil(prominence, lantern)` sits in a stack behind the card text: shader veil,
  corner filaments painter and border alpha. `LanternLayer` tracks the pointer in a
  `MouseRegion` at stream level and passes the lantern position to visible cards
  through an `InheritedNotifier`.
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
| P2 | **Contrast floor**: for every token × surface × role × prominence, `contrastRatio(textAlphaFor(..)) ≥ 4.5` for every role (crimson on `elevated` via `crimsonText`) | 01 | prominence ∈ [0, 1] continuous |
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
