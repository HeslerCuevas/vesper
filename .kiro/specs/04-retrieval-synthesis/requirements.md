# Requirements Document — 04 Retrieval & Synthesis

## Introduction

This spec covers SRS Phase 4 (Human-Memory Retrieval) and Phase 5 (Synthesis, Connections
& Discovery):

- hybrid search with fuzzy human-memory query patterns;
- mood and color/layout search;
- highlighting and audio jump-to;
- cited cross-capture answers;
- the Séance Planchette and Astral Threads;
- Memory Threads;
- Compile;
- the Contradiction Detector with Phantom Double-Exposure;
- the Astral Sea map;
- People Dossiers;
- the Serendipity Daily Shuffle.

## Glossary

- **Hybrid search** — lexical (FTS5) + semantic (embeddings) + structured filters, fused
  by Reciprocal Rank Fusion (RRF).
- **Query plan** — the structured interpretation of a query: free text, time range,
  modality, people, place, weather, mood, colors, layout tags.
- **Memory Thread** — a relationship edge between two cards (`semantic_link`,
  `contradiction`, `serendipity`).
- **Dossier** — an auto-maintained profile of a person mentioned across cards.

## Requirements

### Requirement 1: Unified hybrid search

**User Story:** As a user, I want one search box that understands how I remember things,
so that I can find anything I saved without recalling exact words.
**Traces:** REQ-RET-01, REQ-POL-02, NFR-02, NFR-04

#### Acceptance Criteria

1. THE app SHALL provide one primary search input in the stream header, also summonable
   from anywhere with `Ctrl/Cmd+K` (the Summon palette) and `/`.
2. THE search SHALL combine FTS5 over all text (headline, summary, raw text, transcript,
   OCR, link snapshot, tags, entities, context stamp), cosine similarity over card
   embeddings, and structured filters from the query plan, fused with RRF.
3. WHEN the user types THE first lexical and structured results SHALL appear in under
   400 ms for a vault of 1,000 cards, and semantic re-ranking SHALL merge in when the
   query embedding returns.
4. IF the embedding endpoint is unavailable THE search SHALL return lexical and structured
   results only, with no error shown.
5. THE Summon palette SHALL also list commands: jump to Stream, Grimoire, Astral Sea or
   Dossiers; toggle vibe and color filters; quick capture.

### Requirement 2: Human-memory query patterns

**User Story:** As a user, I want to search by when, where, what kind and who, so that
fuzzy recollections still find the right card.
**Traces:** REQ-RET-02, REQ-CAP-04

#### Acceptance Criteria

1. THE query parser SHALL extract time ranges relative to now ("last Tuesday", "this
   month", "3 weeks ago", "in October") and apply them to `createdAt`.
2. THE parser SHALL extract context filters for weather ("while it was raining"), place
   names present in the vault, and day/time ("at night", "on the weekend").
3. THE parser SHALL extract modality filters ("voice notes", "screenshots", "links",
   "receipts" → the layout tag `receipt`) and person filters matching dossier names or
   aliases.
4. WHEN a query mixes patterns (for example "voice notes mentioning Carlos") THE results
   SHALL satisfy every hard filter, ranked by the remaining text.
5. THE search UI SHALL show the interpreted filters as removable chips ("🎙 Voice ·
   👤 Carlos").

### Requirement 3: Mood & Vibe search (Innovation #5)

**User Story:** As a user, I want to find things by how I felt, so that I can revisit what
inspired or stressed me.
**Traces:** REQ-RET-03, REQ-DIG-04

#### Acceptance Criteria

1. THE search SHALL map mood phrases ("things that inspired me", "funny stuff", "rants
   when I was stressed") to the mood vocabulary and filter or boost by `moodProfile`.
2. THE search area SHALL show one-click vibe filter chips for the mood vocabulary, with
   counts.

### Requirement 4: Visual Color & Layout search (Innovation #6)

**User Story:** As a user, I want to search screenshots by what they looked like, so that
"that dark purple website" just works.
**Traces:** REQ-RET-04, REQ-DIG-02

#### Acceptance Criteria

1. THE parser SHALL recognize color words and modifiers ("dark purple", "emerald green",
   "light blue") from the color lexicon, and layout words ("chart", "menu", "receipt",
   "flyer", "pricing table", "on the right").
2. THE search SHALL score image cards by the minimum CIEDE2000 distance between the query
   color and each palette color (weighted by palette share), plus layout tag matches.
3. THE search area SHALL offer a color swatch filter row (12 swatches) for one-click color
   filtering.

### Requirement 5: Instant highlighting and audio jump-to

**User Story:** As a user, I want to see exactly why a card matched and jump to that
moment in a recording, so that I don't scrub through audio.
**Traces:** REQ-RET-05, REQ-SPK-05

#### Acceptance Criteria

1. THE result cards SHALL highlight the exact matching snippet in the preview (a soft terracotta underline, no glow), drawn from whichever field matched (transcript, OCR, text, link
   snapshot).
2. WHEN a match falls inside a transcript segment THE snippet SHALL show the timestamp
   (`▶ 01:42`), and clicking it SHALL open the card and start playback within ±1 s of the
   matching segment.

### Requirement 6: Synthesized cross-capture answers with citations

**User Story:** As a user, I want a question answered from all my captures with sources,
so that I get the answer and can verify it.
**Traces:** REQ-RET-06, SRS §4 item 4 (single-shot only)

#### Acceptance Criteria

1. WHEN the query is a question (ends with "?", starts with an interrogative, or asks for
   "all/every/list") THE app SHALL request a synthesized answer from the top 12 results.
2. THE answer card SHALL appear above the results with 2–6 bullets, and EVERY bullet SHALL
   carry clickable citation badges `[n]` that scroll to and pulse the cited card.
3. THE client SHALL discard any citation that doesn't refer to a card sent in the
   request (PBT P10), and SHALL drop a bullet left with no valid citation.
4. THE answer SHALL be single-shot: no follow-up chat input SHALL be offered.
5. IF synthesis is unavailable THE answer card SHALL be hidden, and results SHALL show
   normally.

### Requirement 7: Séance Planchette & Astral Threads

**User Story:** As a user, I want search to visibly lock onto the memories and show how
they connect, so that I understand the results at a glance.
**Traces:** REQ-SPK-02, NFR-03, REQ-POL-03

#### Acceptance Criteria

1. WHEN results arrive THE app SHALL animate a quiet planchette (a thin stone ring) that glides to the top 3 results in rank order (420 ms per hop) and locks on with a small terracotta dot.
2. THE app SHALL draw fine hairline Bézier threads between visible result cards that share a
   Memory Thread or are co-cited in the answer, behind the cards.
3. Search hits SHALL render at full clarity (the lantern effect), regardless of decay.
4. WHILE motion is reduced THE planchette SHALL appear on the first result without gliding,
   and threads SHALL render statically.

### Requirement 8: Automatic Memory Threads

**User Story:** As a user, I want related captures linked automatically across time and
format, so that ideas find each other.
**Traces:** REQ-SYN-01, PBT P6

#### Acceptance Criteria

1. WHEN a card is digested THE system SHALL create `semantic_link` threads to existing
   cards whose cosine similarity is ≥ 0.78, or who share ≥ 2 named entities, keeping at
   most 5 per card, with an explanation from the Oracle when available.
2. THE thread graph SHALL never contain self-links or duplicate edges, SHALL be traversable
   in both directions, and SHALL drop all edges of a deleted card (PBT P6).
3. THE inspection view SHALL list Connected Memories with their explanation and format
   badges.

### Requirement 9: One-click Compile

**User Story:** As a builder, I want to turn several scattered notes into a clean outline
or checklist, so that sparks become usable output.
**Traces:** REQ-SYN-02, SRS §4 item 6

#### Acceptance Criteria

1. THE stream and search results SHALL support multi-select (long press on touch,
   `Ctrl/Cmd`-click or the `X` key on desktop), and the inspection view SHALL offer
   "Select thread".
2. WHEN 2 or more cards are selected THE app SHALL offer Compile as **Outline**,
   **Checklist** or **Executive Summary**.
3. THE compiled Markdown SHALL cite source cards, and SHALL offer one-click Copy and
   Download `.md`.
4. Compile SHALL NOT generate essays, emails or first-person prose in the user's voice.

### Requirement 10: Contradiction Detector and Phantom Double-Exposure (Innovation #7)

**User Story:** As a user, I want to notice when today's plan conflicts with something I
said before, so that I see my evolving beliefs.
**Traces:** REQ-SYN-03, REQ-SPK-04, GR-02, GR-05

#### Acceptance Criteria

1. WHEN the Oracle reports a contradiction with confidence ≥ 0.7 THE system SHALL create a
   `contradiction` thread between the two cards, with quoted spans and an explanation.
2. THE newer card SHALL show a corner badge with a subtle chromatic double-exposure offset.
   No other part of the card SHALL be distorted.
3. WHEN the user hovers or taps the badge THE earlier card SHALL drift in beside it as a
   translucent ghost card showing both quoted spans side by side.
4. THE ghost view SHALL offer "Dismiss" (hides the flag) and "Resolved — I changed my mind"
   (records a resolution note). Neither action deletes a card.
5. THE contradiction SHALL appear in the inspection view under Contradiction Alerts.

### Requirement 11: The Astral Sea — Spatial Memory Map (Innovation #8)

**User Story:** As a visual thinker, I want my whole vault as an explorable star chart, so
that I can find things by where they live.
**Traces:** REQ-SYN-04, REQ-SPK-06, NFR-03

#### Acceptance Criteria

1. THE Astral Sea view SHALL render every card as a star node positioned by topic
   clustering, with clusters drawn as softly pulsing constellations labeled with their
   top tags.
2. THE map SHALL draw threads as faint stone lines (contradictions as a doubled line), and People Dossiers as terracotta wax-seal nodes linked to their cards.
3. THE map SHALL support pan, pinch or scroll zoom, keyboard pan/zoom, and search-focus
   (typing a query highlights matches and flies the camera to the best one).
4. WHEN the user taps a node THE card preview SHALL open, with the inspection view one more
   tap away.
5. THE map SHALL sustain ≥ 55 FPS with 1,000 nodes on the reference laptop, and layout SHALL
   be computed off the UI thread.
6. Switching between the Stream and the Astral Sea SHALL keep the selected card.

### Requirement 12: People Dossiers (Innovation #9)

**User Story:** As someone who meets many people, I want an automatic profile of each
person I mention, so that I remember what matters about them.
**Traces:** REQ-SYN-05

#### Acceptance Criteria

1. WHEN a person entity appears in 2 or more cards THE system SHALL create or update a
   People Dossier, merging aliases (case-insensitive name match, and first name when it's
   unambiguous in the vault).
2. THE dossier SHALL show aggregated traits and preferences (Oracle), shared
   recommendations, open action items involving them, and a chronological feed of every
   card mentioning them.
3. THE Dossiers section SHALL list all dossiers as wax-sealed cards, sorted by most recent
   mention.
4. THE user SHALL be able to rename a dossier or merge two of them. Neither action is ever
   required.

### Requirement 13: Serendipity Daily Shuffle (Innovation #10)

**User Story:** As a creative person, I want an old forgotten memory paired with a recent
one, so that I rediscover surprising connections.
**Traces:** REQ-SYN-06, REQ-SPK-06

#### Acceptance Criteria

1. ONCE per local day THE system SHALL select one card older than 21 days and one card
   from the last 7 days that share a non-obvious connection (embedding similarity between
   0.55 and 0.78, or a shared entity across different topics), plus a 1-sentence
   explanation.
2. THE stream SHALL show the pairing as a subtle Serendipity card near the top, and the
   Astral Sea SHALL show it as a small feather-marked bottle card drifting ashore.
3. THE Serendipity card SHALL offer "Shuffle again", which picks a new pair immediately.
4. THE system SHALL record the pairing as a `serendipity` thread and SHALL NOT repeat a
   pair within 30 days.
