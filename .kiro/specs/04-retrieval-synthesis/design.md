# Design Document — 04 Retrieval & Synthesis

## Overview

```
SearchBar / SummonPalette
   │ query (debounced 120 ms)
   ▼
QueryParser (vesper_core)  ──►  QueryPlan {text, timeRange?, modalities, people, places,
   │                                       weather, dayparts, moods, colors[], layoutTags}
   ├─► LexicalSearch   (FTS5 bm25 on text, hard filters in SQL)        ~10–40 ms
   ├─► StructuredSearch (mood / color / layout scoring in Dart)         ~5 ms
   └─► SemanticSearch  (POST /v1/embed → cosine over in-memory matrix)  ~150–300 ms
          ▼
   RankFusion (RRF k = 60, weights) → Results[] {card, score, highlight span, seekSec?}
          ├─► PlanchetteOverlay + AstralThreadsOverlay
          └─► if question → POST /v1/synthesize(top 12) → AnswerCard (validated citations)
```

All scoring math lives in `vesper_core/src/search` and `src/color`, so it's testable
and reusable by the MCP server.

## Search engine

### QueryParser

- Tokenizes the query and runs extractors in order. Each extractor consumes its span,
  so free text is what's left over:
  1. Time (`TemporalResolver` in range mode: "last Tuesday" → that local day, "this
     month", "3 weeks ago" → a ±3-day window, month names, "yesterday", "recently" →
     14 days).
  2. Modality ("voice notes/recordings", "screenshots/images/photos", "links/articles",
     "notes").
  3. Layout ("receipt", "flyer", "chart", "menu", "pricing table", "mockup", "on the
     right/left").
  4. Color (the lexicon of about 140 names plus `dark/light/deep/pale/neon` modifiers →
     a Lab target).
  5. Mood (a synonym map: "inspired me" → inspired, "funny/lol" → funny, "rants/stressed"
     → stressed, …).
  6. Weather ("rain/raining/rainy", "sunny/clear", "cloudy/overcast", "snow").
  7. Daypart ("at night", "morning", "weekend").
  8. People (against dossier names and aliases) and places (against distinct
     `contextStamp.locationName` values).
- `isQuestion` heuristic for Requirement 6.1.
- Hard filters: time, modality and people. Soft boosts: mood, color, layout, weather,
  daypart and place. When a soft-only query has no text, its scores become the ranking.

### Lexical

- FTS5 `MATCH` with prefix terms (`term*`) on the remaining text, ranked by `bm25()`
  with column weights (headline 4, tags 3, entities 3, summary 2, transcript/ocr/raw 1,
  snapshot 0.5).
- `snippet()` and `highlight()` give the matched span. The source column tells the UI
  which field matched. For transcript matches, the span offset maps to the
  `transcriptSegments` entry → `seekSec`.

### Semantic

- `EmbeddingIndex` loads all vectors into one `Float32List` (n × 512, L2-normalized) at
  startup and keeps it in sync on insert and delete. Dot products run over the matrix.
  1,000 × 512 takes about 2 ms in Dart AOT and about 6 ms on web.
- The query embedding comes from `/v1/embed`, memoized by query string for the session.

### Structured scoring

- Color: `score = max_i (share_i × (1 − clamp(ΔE00(query, palette_i) / 40, 0, 1)))`.
- Layout: Jaccard similarity between the query layout tags and the card layout tags.
- Mood: 1 for a primary vibe match, 0.6 for a tag match.

### Fusion

`RRF(card) = Σ_s w_s / (60 + rank_s(card))`, with weights lexical 1.0, semantic 1.0,
structured 0.8, normalized to [0, 1] by dividing by the maximum attainable value. Ties
are broken by `createdAt` desc, then `id`, so ranking doesn't depend on insertion order
(PBT P10).

## Synthesized answers

- `POST /v1/synthesize {question, now, timezone, cards: [{ref: 1..12, id, headline,
  summary, snippets, createdAt}]}` → Sonnet with forced tool output `{bullets: [{text,
  refs: [int]}]}`.
- Client validation: keep only refs in 1..12 that map to sent IDs, drop bullets with no
  valid ref, and cap at 6 bullets. Property: the output's ref set is a subset of the
  input ref set for arbitrary model outputs (P10b).
- UI: `AnswerCard` with a serif headline "From your vault", bullets, `[n]` badges →
  `scrollToCard(id)` + a pulse animation.

## Planchette & Astral Threads

- `PlanchetteOverlay` sits in the stream's `Stack` and reads card rects through
  `GlobalKey`s registered by visible result cards (`ResultRectRegistry`).
- The planchette is a `CustomPainter`: a thin 1.5 dp `textSecondary` ring with a small
  pointer tip, no lens, gradient or highlight. It glides along a spring path through the
  top 3 rects, and a small terracotta dot appears in its center when it locks on.
- `AstralThreadsOverlay` draws cubic Béziers between the centers of linked visible
  cards (shared threads or answer co-citations): a 1 dp `mist` stroke at 40% (terracotta only for cited-answer threads), no glow, with a dash offset animated slowly. It sits under the cards, so text is
  never covered.
- Reduced motion: the planchette renders static on result #1, and threads are static.

## Threads, contradictions, dossiers and serendipity

### ThreadGraph (`vesper_core/src/graph/thread_graph.dart`)

- Canonical edge key is `(min(a, b), max(a, b), type)`. `add` rejects `a == b` and
  dedupes by key, keeping the higher confidence. `removeCard(id)` drops every incident
  edge. `neighbors(id)` reads both directions.
- The same rules are mirrored in the Drift `threads` table (`a_id < b_id` CHECK and a
  UNIQUE constraint).
- **PBT P6**: random sequences of `addProposal(a, b, type)`, `deleteCard(x)` and
  `addCard` against a reference set model. It checks no self-links, no duplicates,
  symmetric neighbors, and no dangling edges.

### Thread creation on apply

After `DigestApplier` writes the embedding, `ThreadWeaver` computes the local top-k
cosine similarities (≥ 0.78) and entity overlap (≥ 2 shared), merges the Oracle
explanations by target ID, and writes at most 5 `semantic_link` edges.

### Contradictions

- Oracle returns `{targetCardId, confidence, newSpan, oldSpan, explanation}`. Anything
  below 0.7 is dropped. Both spans must be substrings of the respective card text
  (validated on the client), otherwise it's dropped.
- `PhantomBadge`: a 20 dp corner glyph drawn three times with ±1.5 dp RGB channel
  offsets (a doubled outline in warm stone, no chroma) at low alpha. Only the badge is offset.
- `GhostCard`: on hover or tap, the earlier card renders at 0.55 opacity with a slight
  blur behind and offset to the side (desktop) or below (compact). The spans are
  highlighted in both cards, with Dismiss and Resolve actions writing
  `thread.resolution`.

### Dossiers

- `DossierBuilder` runs after each apply. It extracts person entities, normalizes them
  (case-fold, trim titles), and matches existing dossiers by name or alias. A first-name
  match counts only when one dossier has that first name. A dossier is created at ≥ 2
  mentions.
- Traits come from Oracle `dossierTraits` (with a source card ID each). Open action
  items are joined where the title or context mentions the person or the source card is
  in the feed.
- UI: `DossierCard` with a wax seal (an SVG-like painter in terracotta with a
  stamped initial) and a portrait silhouette (generated geometric avatar, no photos).

### Serendipity

- `SerendipityPicker` (`vesper_core`, deterministic with a seed of
  `yyyy-mm-dd + shuffleCount`): candidate old cards are older than 21 days, recent cards
  are under 7 days old. Pairs score in the band 0.55–0.78 cosine, or share an entity
  with disjoint topic tags. Pairs from the last 30 days are excluded. The explanation
  comes from Oracle at digestion (`threads[].explanation`) when available, otherwise
  from `/v1/synthesize` in pair mode, otherwise a template ("Both mention Carlos —
  3 months apart").
- The result is stored as a `serendipity` thread plus `settings.lastSerendipityDate`.

## Astral Sea

- **Layout worker** (`Isolate.run` on mobile; on web, where isolates aren't available,
  the same function runs in chunks of about 4 ms per frame so the UI never stalls):
  1. k-means on embeddings (k = round(√(n/2)), max 12) → clusters.
  2. Cluster centers placed on a golden-angle spiral.
  3. Nodes placed by a force-directed relaxation inside each cluster (80 iterations).
     Plain O(n²) per cluster is fast enough at these sizes, so Barnes-Hut isn't needed.
     The result is cached by the vault version.
- **Rendering**: an `InteractiveViewer`-style custom camera (pan/zoom transform) and a
  single `CustomPainter` that draws:
  1. starfield noise;
  2. constellation hulls (soft pulsing gradients);
  3. thread lines;
  4. star nodes (size by recency, brightness by prominence);
  5. dossier seal nodes;
  6. labels at zoom thresholds.

  Hit testing uses a uniform grid spatial index. One paint pass per frame, with
  `Picture` caching for static layers.
- Search-focus reuses `QueryParser` + lexical search to highlight nodes, and animates
  the camera to the top hit.
- Serendipity bottle: a small feather-marked card bobbing at the "shore" (the map's
  lower edge) on the ambient ticker. Tapping it opens the pair.

## Compile

- `SelectionController` (a set of card IDs) with a bottom action bar when the set is
  non-empty.
- `POST /v1/compile {mode: outline|checklist|summary, cards[≤20]}` → Sonnet → Markdown
  with `[n]` refs, then client citation validation (as for answers).
- The result sheet offers rendered Markdown, Copy, and Download `.md` (a web blob, or
  share/save on mobile).
- The prompt forbids first-person voice and essay/email formats (SRS §4 item 6).

## Error handling

| Failure | Behavior |
|---|---|
| Embed timeout (> 1.5 s) | Keep lexical + structured results, no semantic merge |
| Synthesize fails | Hide the answer card |
| Compile fails | Inline error in the sheet with Retry. The selection is kept |
| Layout worker fails | Fall back to a simple grid-by-cluster layout |
| Contradiction spans not found | Drop the contradiction silently |

## Testing strategy

- `vesper_core`:
  - Parser tables for every pattern in Requirement 2.
  - **P10**: fused ∈ [0, 1], permutation invariance, exact keyword hit present.
  - **P10b**: citation validation.
  - **P6**: thread graph (stateful).
  - Color: ΔE00 symmetry, identity = 0, and lexicon names mapping to their own hex at
    distance 0.
  - Serendipity: determinism per seed, the band constraint, and no repeat within 30 days.
- App:
  - Search latency benchmark over a 1,000-card synthetic vault (< 400 ms to first
    results).
  - Widget tests for filter chips, the answer card with invalid refs dropped, and the
    phantom badge and ghost.
  - Astral Sea frame timing test (1,000 nodes) via `flutter drive --profile` on web.
- Evidence: GIFs of the planchette lock-on and the Astral Sea fly-to.
