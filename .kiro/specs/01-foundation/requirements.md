# Requirements Document — 01 Foundation

## Introduction

This spec lays the ground every other Vesper feature stands on:

- the monorepo and its quality gates;
- the shared domain model and wire contracts (SRS §6);
- local-first storage;
- the Costume Contest design system;
- the responsive app shell;
- the pre-seeded Guest Vault;
- the decay engine with the Mists of Forgetfulness and the lantern;
- the shared effects infrastructure;
- the `vesper-vault` MCP server.

When Phase 1 is done, a judge can open the web build and scroll a responsive, misted
stream of Guest Vault Index Cards, with nothing else built yet.

It also holds the master **property-based testing plan** for the whole product
(`design.md` §Correctness Properties). Each later spec implements the properties it owns.

## Glossary

- **Card / MemoryCard** — one memory, rendered as an archival Index Card.
- **Guest Vault** — the bundled, pre-digested demo dataset loaded on first run.
- **Prominence** — a card's visual clarity in [0.45, 1.0], produced by the decay engine.
- **Lantern** — the pointer-following (or focus or search) light that restores full clarity.
- **vesper_core** — the pure Dart package that holds all domain logic.
- **Contract** — a JSON Schema in `contracts/` defining a wire format.

## Requirements

### Requirement 1: Monorepo scaffold and quality gates

**User Story:** As the solo developer, I want a clean monorepo with strict analysis and
fast checks, so that every later task starts from a working baseline.
**Traces:** HACK-02, HACK-03, HACK-04, NFR-06, SRS §8.4

#### Acceptance Criteria

1. THE repository SHALL contain `app/` (Flutter, web + Android + iOS platforms),
   `packages/vesper_core/` (pure Dart), `tools/vesper_vault_mcp/`, `contracts/`, `crew/`,
   `backend/` and `docs/`, matching `structure.md`.
2. THE Dart packages SHALL use strict analysis (`strict-casts`, `strict-inference`,
   `strict-raw-types`), and `dart analyze --fatal-infos` SHALL report zero issues.
3. THE repository SHALL keep the root `LICENSE` (GNU AGPL-3.0) unchanged and SHALL NOT list
   `.kiro` or any subdirectory in `.gitignore`.
4. THE repository SHALL include `.env.example` documenting every runtime variable with
   placeholder values, and SHALL contain no secrets.
5. WHEN a commit is pushed to `develop` THE CI workflow SHALL run analysis, `vesper_core`
   tests (including PBT) and app widget tests, and build the web app.

### Requirement 2: Domain model and wire contracts

**User Story:** As a developer, I want one authoritative definition of every entity, so
that the app, the backend, the crew and the MCP server never drift apart.
**Traces:** SRS §6.1, NFR-06

#### Acceptance Criteria

1. THE system SHALL define JSON Schemas in `contracts/` for `MemoryCard`, `MemoryThread`,
   `ActionItem`, `PersonDossier`, `NotificationEvent`, `ContextStamp`, `DigestRequest`
   and `DigestResult`, covering every field listed in SRS §6.1.
2. THE `vesper_core` package SHALL provide immutable Dart models for each schema, with
   JSON serialization that round-trips without loss.
3. WHEN a fixture in `contracts/fixtures/valid/` is validated THE contract test SHALL
   accept it, AND WHEN a fixture in `contracts/fixtures/invalid/` is validated THE
   contract test SHALL reject it.
4. THE `MemoryCard` model SHALL keep raw inputs (`text`, audio reference + duration,
   image reference, source URL) separate from derived fields, so that derived data can
   never overwrite the original.
5. THE models SHALL represent `digestionStatus` as exactly `divining | indexed | failed`,
   plus a `digestion.mode` of `remote | local` and a list of `failedSteps`.

### Requirement 3: Local-first storage

**User Story:** As a user, I want my vault saved instantly on my device, so that capture
never waits on the network and nothing is lost offline.
**Traces:** NFR-01, NFR-04, GR-02, GR-03, GR-04, REQ-DIG-05

#### Acceptance Criteria

1. THE app SHALL persist all entities in a local SQLite database through Drift, on
   Android/iOS (native SQLite) and on web (SQLite WASM with OPFS, or IndexedDB fallback).
2. THE database SHALL maintain an FTS5 index over headline, summary, raw text,
   transcript text, OCR text, link snapshot text, tags and entity names.
3. WHEN a card is inserted THE repository SHALL commit it in under 50 ms on a mid-range
   device for a vault of up to 1,000 cards.
4. THE storage layer SHALL store original media bytes unmodified (filesystem on mobile,
   a blob table on web) and SHALL return them on request byte-for-byte.
5. THE storage layer SHALL expose exactly one card-deletion path,
   `deleteExpiredCard(id, now)`, which SHALL refuse any card whose `expiresAt` is null
   or later than `now`.
6. THE database SHALL include versioned migrations, and opening an older schema SHALL
   migrate without data loss.

### Requirement 4: Design system and theme

**User Story:** As a judge, I want a quiet, warm, editorial look, so that the app feels
commercial-grade and content-first rather than a generic dark dashboard or a Halloween
gimmick.
**Traces:** SRS §5.1-5.3 (superseded in look by the approved reference screens in
`docs/design-reference/`), GR-05, NFR-07

#### Acceptance Criteria

1. THE app SHALL define the approved palette (canvas `#0B0A09`, surface `#141210`,
   elevated `#1C1917`, hairline `#F4EEE4` at 7%, text `#EFEAE2`, strong text `#DFD8CE`,
   secondary text `#9C948A`, the single terracotta accent `#C45D4D`, small accent text
   `#D46A5A`, the deeper Capture fill `#B4503F` and its white label) once in `vesper_core`, wrap it in
   `app/lib/theme/`, and widgets SHALL reference tokens only. THE app SHALL NOT use any
   second accent hue, glow, drop shadow, gradient (outside `lib/fx/`), colored card
   outline, emoji or middot-chained metadata (enforced by an automated test).
2. THE app SHALL bundle Source Serif 4 and Inter with their OFL license files, SHALL
   NOT fetch fonts at runtime, and SHALL NOT bundle or use any monospace font.
3. THE app SHALL use `lucide_icons_flutter` at the 1.5 px weight through a single
   `VesperIcons` class, and no other icon set.
4. THE theme SHALL implement the type ramp, spacing grid, radii and motion durations
   defined in `design-system.md`.
5. FOR every text role and surface pair used by the theme, and for the label on the
   terracotta fill, THE contrast ratio SHALL be at least 4.5:1 (verified by an
   automated test).
6. THE canvas SHALL render a subtle procedural noise at about 2% intensity without any
   image asset.

### Requirement 5: Responsive app shell and navigation

**User Story:** As a user on a phone or a desktop, I want a layout built for my screen,
so that the app never feels like a stretched phone.
**Traces:** NFR-05, REQ-POL-02, REQ-POL-03, `responsive.md`

#### Acceptance Criteria

1. THE shell SHALL switch layouts at the breakpoints compact (< 600), medium (600–1023),
   expanded (1024–1439) and large (≥ 1440), as defined in `responsive.md`.
2. WHILE the layout is compact THE shell SHALL show the translucent bottom navigation
   (Stream, Grimoire, Astral Sea, Dossiers) with the inline capture card at the end of
   the stream; WHILE medium it SHALL show an icon rail, and WHILE expanded or wider it
   SHALL show the 232 dp sidebar with the 340 dp detail drawer, as defined in
   `responsive.md`.
3. THE shell SHALL provide routes for Capture Stream, Temporal Grimoire, Astral Sea and
   People Dossiers, plus Settings. Unbuilt sections SHALL show a themed placeholder.
4. WHEN the user presses `Ctrl/Cmd + K` THE shell SHALL open a placeholder Summon palette
   that already supports jumping between sections. Search is added in spec 04.
5. THE header SHALL show a persistent audio toggle (muted by default) and a
   reduced-motion toggle. Both SHALL persist locally.
6. WHEN the platform requests reduced motion or the user enables the toggle THE app SHALL
   expose a single `motionPolicy` that every effect reads.
7. THE layout SHALL render without overflow at 390×844, 1280×720 and 1440×900, and at
   1.3× text scale.

### Requirement 6: Pre-seeded Guest Vault

**User Story:** As a judge, I want to land in a rich, realistic vault with no sign-up,
so that I see the magic within 15 seconds.
**Traces:** REQ-DEMO-01, REQ-DEMO-02, NFR-04, NFR-07

#### Acceptance Criteria

1. WHEN the app starts with an empty database THE app SHALL import the bundled Guest Vault
   without any registration step.
2. THE Guest Vault SHALL include at least 24 cards spanning today, 3 days ago, 3 weeks
   ago and 6 months ago. It SHALL include voice notes (with audio and transcript), a
   Brain Dump, screenshots, links, text notes, a comparison table, a person mentioned in
   3 or more cards, a contradiction pair, upcoming deadlines, a goal with micro-steps, and
   a note expiring within 10 minutes of import.
3. THE importer SHALL rebase all seed timestamps relative to the moment of import, so
   that relative ages (today, 3 days, 3 weeks, 6 months) stay true on any date.
4. THE Guest Vault SHALL ship fully digested (headlines, tags, transcripts, OCR, palettes,
   moods, threads, action items, dossiers and embeddings), so it works with no backend.
5. THE settings screen SHALL offer "Reset Guest Vault", which restores the seed after
   explicit confirmation. This is a settings action, not part of capture, so GR-02 does
   not apply.
6. ALL seed media SHALL be original or generated by us, and its provenance SHALL be
   recorded in `docs/ASSET_LICENSES.md`.

### Requirement 7: Decay engine, Mists of Forgetfulness and the lantern

**User Story:** As a user, I want stale clutter to fade into mist without being deleted,
so that fresh memories stand out and old ones are one hover away.
**Traces:** REQ-SPK-01, REQ-BRW-05, GR-03, GR-05, NFR-03

#### Acceptance Criteria

1. THE decay engine SHALL compute prominence from `days_since_last_interaction`: 1.0 for
   0–3 days, continuous and non-increasing after that, reaching 0.65 at 4 days and 0.45
   at 14 days, and staying at 0.45 beyond 14 days.
2. WHILE a card is pinned THE decay engine SHALL return prominence 1.0 regardless of age.
3. THE engine SHALL compute text alpha as `max(prominence, roleFloor)`, so that every text
   role stays at ≥ 4.5:1 contrast at every prominence.
4. THE stream SHALL render mist veils, frost/cobweb corner filaments and border fading in
   proportion to `1 − prominence`, without drawing over the text.
5. WHEN a pointer hovers a card, the card receives keyboard focus, or the card is a
   search hit THE card SHALL animate to full clarity within 120 ms (instantly under
   reduced motion).
6. WHILE a pointer moves over the stream THE app SHALL draw a warm lantern glow under the
   pointer that clears the mist within its radius.
7. WHEN the user opens, edits, pins or completes an action on a card THE system SHALL
   update `lastInteractedAt`, resetting its decay.
8. ON touch devices THE card nearest the vertical center of the viewport SHALL act as lit
   (the reading band), and a long press SHALL light the pressed card.

### Requirement 8: Effects infrastructure

**User Story:** As a developer, I want shared, efficient effect plumbing, so that six
spooky mechanics can run together at 60 FPS on phones and laptops.
**Traces:** NFR-03, REQ-POL-03, approved shader resolution

#### Acceptance Criteria

1. THE app SHALL drive all ambient animation from one shared ticker that pauses when the
   app is backgrounded or the browser tab is hidden.
2. THE app SHALL load fragment shaders through a loader that falls back to a non-shader
   painter WHEN compilation or loading fails, and SHALL log the fallback once.
3. WHILE `motionPolicy` is reduced THE effects SHALL render static equivalents that keep
   every functional state visible.
4. WHILE scrolling a stream of 200 seeded cards THE web build SHALL sustain ≥ 55 FPS on
   the reference laptop, measured with the performance overlay or DevTools.

### Requirement 9: vesper-vault MCP server

**User Story:** As a developer using Kiro, I want an MCP server that understands Vesper's
vault, so that agents can inspect seed data and validate invariants while building.
**Traces:** SRS §8.4 item 5

#### Acceptance Criteria

1. THE `vesper_vault_mcp` server SHALL run over stdio via `dart run` and load a vault JSON
   file given by `--vault`.
2. THE server SHALL expose the tools `vault_stats`, `list_cards` (filter by modality, age
   and pinned), `get_card`, `validate_vault` (schema + invariants), `preview_decay`
   (prominence at a given date) and `preview_expiry` (cards that would dissolve at a given
   date).
3. THE server SHALL reuse `vesper_core` for all calculations and SHALL be read-only.
4. WHEN the server is built THE `vesper-vault` entry in `.kiro/settings/mcp.json` SHALL be
   enabled.
