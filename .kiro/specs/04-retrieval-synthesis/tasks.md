# Implementation Plan — 04 Retrieval & Synthesis

Target window: **Nov 28 – Dec 1, 2026**. Search (tasks 1–5) lands by Nov 29. Synthesis
features (tasks 6–10) land Nov 30 – Dec 1. Depends on specs 01 and 02. Each top-level
task ends with a commit pushed to `develop`.

- [ ] 1. Query understanding and scoring in `vesper_core`
  - [ ] 1.1 `QueryParser` extractors (time range, modality, layout, color, mood, weather, daypart, people, places) and `isQuestion`
    - _Requirements: 2.1–2.4, 3.1, 4.1, 6.1_
  - [ ] 1.2 Color lexicon (~140 names, OFL/CC0 sourced or authored), Lab conversion, CIEDE2000, palette scoring + properties
    - _Requirements: 4.2_
  - [ ] 1.3 Mood synonyms and layout Jaccard scoring
    - _Requirements: 3.1, 4.2_
  - [ ] 1.4 `RankFusion` (RRF) and PBT **P10** (bounds, permutation invariance, exact hit included)
    - _Requirements: 1.2_

- [ ] 2. Search pipeline in the app
  - [ ] 2.1 `LexicalSearch` (FTS5 bm25 with column weights, prefix terms, hard filters in SQL, snippet + source column)
    - _Requirements: 1.2, 2.4, 5.1_
  - [ ] 2.2 `EmbeddingIndex` (contiguous Float32 matrix, kept in sync) and `SemanticSearch` with query-embedding memo and a 1.5 s timeout
    - _Requirements: 1.2, 1.3, 1.4_
  - [ ] 2.3 `SearchController` (debounce, progressive lexical → semantic merge) and a latency benchmark on a 1,000-card synthetic vault
    - _Requirements: 1.3_
  - [ ] 2.4 Search UI: header bar, interpreted filter chips, vibe chips with counts, color swatch row, results grid
    - _Requirements: 1.1, 2.5, 3.2, 4.3_
  - [ ] 2.5 Summon palette upgrade: memory search + commands
    - _Requirements: 1.1, 1.5_

- [ ] 3. Highlighting and audio jump-to
  - [ ] 3.1 Highlight span rendering (soft terracotta underline, no glow) for every source field
    - _Requirements: 5.1_
  - [ ] 3.2 Transcript match → `seekSec`, the `▶ mm:ss` chip, and `EvpPlayer.openAt` (spec 03) within ±1 s
    - _Requirements: 5.2_

- [ ] 4. Séance Planchette & Astral Threads
  - [ ] 4.1 `ResultRectRegistry` and `PlanchetteOverlay` painter (thin stone ring) + spring glide + terracotta lock dot
    - _Requirements: 7.1, 7.3_
  - [ ] 4.2 `AstralThreadsOverlay` (Béziers behind the cards, glow, slow dash)
    - _Requirements: 7.2_
  - [ ] 4.3 Reduced-motion static variants and evidence GIF
    - _Requirements: 7.4_

- [ ] 5. Synthesized answers
  - [ ] 5.1 Backend `synthesize` handler (Sonnet, forced tool output, quota)
    - _Requirements: 6.1, 6.2_
  - [ ] 5.2 Client citation validation + PBT **P10b**
    - _Requirements: 6.3_
  - [ ] 5.3 `AnswerCard` with `[n]` badges → scroll + pulse; hidden on failure; no follow-up input
    - _Requirements: 6.2, 6.4, 6.5_

- [ ] 6. Memory Threads
  - [ ] 6.1 `ThreadGraph` in `vesper_core` + PBT **P6** (stateful)
    - _Requirements: 8.2_
  - [ ] 6.2 Drift constraints (`a_id < b_id` CHECK, UNIQUE) and the `ThreadWeaver` on apply (cosine ≥ 0.78 or ≥ 2 shared entities, ≤ 5 edges, Oracle explanations)
    - _Requirements: 8.1, 8.2_
  - [ ] 6.3 Connected Memories section in the inspection view
    - _Requirements: 8.3_

- [ ] 7. Contradiction Detector + Phantom Double-Exposure
  - [ ] 7.1 Apply Oracle contradictions (≥ 0.7, span validation) as `contradiction` threads
    - _Requirements: 10.1_
  - [ ] 7.2 `PhantomBadge` (badge-only chromatic offset) and `GhostCard` reveal with highlighted spans
    - _Requirements: 10.2, 10.3_
  - [ ] 7.3 Dismiss / Resolve actions (no deletion), plus the Contradiction Alerts section in the inspection view
    - _Requirements: 10.4, 10.5_

- [ ] 8. People Dossiers
  - [ ] 8.1 `DossierBuilder` (normalize, alias match, ≥ 2 mentions, traits with sources, open items join)
    - _Requirements: 12.1, 12.2_
  - [ ] 8.2 Dossiers section (wax-sealed cards, recency sort) and dossier detail (traits, recommendations, open items, chronological feed)
    - _Requirements: 12.2, 12.3_
  - [ ] 8.3 Optional rename/merge
    - _Requirements: 12.4_

- [ ] 9. The Astral Sea
  - [ ] 9.1 Layout worker (k-means, spiral clusters, force relaxation, cache by vault version, grid fallback)
    - _Requirements: 11.1, 11.5_
  - [ ] 9.2 Camera (pan/zoom, keyboard) + single-pass painter (starfield, constellations, threads, stars, seals, labels) + spatial-index hit testing
    - _Requirements: 11.1, 11.2, 11.3_
  - [ ] 9.3 Node tap → preview → inspection view; search-focus fly-to; selection kept across view switches
    - _Requirements: 11.3, 11.4, 11.6_
  - [ ] 9.4 Frame timing check with 1,000 nodes (≥ 55 FPS) and evidence GIF
    - _Requirements: 11.5_

- [ ] 10. Serendipity Daily Shuffle
  - [ ] 10.1 `SerendipityPicker` (deterministic seed, band, 30-day no-repeat) + properties
    - _Requirements: 13.1, 13.4_
  - [ ] 10.2 Serendipity card in the stream with "Shuffle again", and the bottle drifting ashore in the Astral Sea
    - _Requirements: 13.2, 13.3_

- [ ] 11. Compile
  - [ ] 11.1 `SelectionController`, multi-select gestures and keys, "Select thread"
    - _Requirements: 9.1_
  - [ ] 11.2 Backend `compile` handler (outline / checklist / summary, no first-person or essay output)
    - _Requirements: 9.2, 9.4_
  - [ ] 11.3 Result sheet with rendered Markdown, citations, Copy and Download `.md`
    - _Requirements: 9.3_

- [ ] 12. Phase checkpoint
  - [ ] 12.1 Run the SRS sample queries against the Guest Vault ("that receipt I saved last Tuesday", "notes I took at the gym while it was raining", "ideas about pricing models", "voice notes mentioning Carlos", "things that inspired me", "that dark purple website", "What are all the restaurant recommendations I saved this month?"); every one returns the intended card(s)
  - [ ] 12.2 Commit, push to `develop`, and ask the user to open the `develop → main` PR
