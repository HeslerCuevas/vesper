---
inclusion: always
---

# Vesper — Product Steering

Vesper is a zero-friction, multi-modal personal memory vault for **Kiroween 2026**
(Costume Contest). It must feel as fast as texting yourself on WhatsApp, silently
digest every capture into a uniform retro **Index Card**, extract tasks and dates into
the **Temporal Grimoire**, and present the archive through a quiet "midnight archival
desk" interface (warm obsidian, warm stone, one terracotta accent; see
`design-system.md`) where every haunting effect does a real job but stays restrained.

The authoritative source of truth is the SRS:
`unified_software_requirements_specification_kiroween_2026.md` (repo root). Load it
with the manual steering file `srs.md` (`#srs` in chat) whenever a decision depends on
exact requirement wording. When this summary and the SRS disagree, the SRS wins,
except for the two approved resolutions recorded in `design-system.md`
(mist text contrast floor, lightweight shaders).

## The Golden Rule

Zero organizational work for the human. 100% of structuring, indexing, linking and
scheduling extraction happens silently in the background.

## The six phases (SRS §3)

| Phase | ID prefix | Promise |
|---|---|---|
| 1. Capture | `REQ-CAP` | Thought → saved card in < 3 s, optimistic card in < 50 ms |
| 2. Digestion | `REQ-DIG` | Transcribe, OCR, archive links, extract metadata — never block, never lose input |
| 3. Browse & triage | `REQ-BRW` | Uniform cards, inspection drawer, action chips, Smart Expiry, pinning |
| 4. Retrieval | `REQ-RET` | Fuzzy human-memory search, mood, color/layout, timestamp jump, cited answers |
| 5. Synthesis | `REQ-SYN` | Threads, Compile, Contradictions, Astral Sea map, People Dossiers, Serendipity |
| 6. Action | `REQ-ACT` | Temporal Grimoire, micro-steps, memory-attached notifications |

## The 11 selected innovations

1. Location & Weather Stamping (`REQ-CAP-04`)
2. Brain Dump continuous stream slicing (`REQ-CAP-05`)
3. Voice-to-Structured-Table (`REQ-CAP-06`)
4. Smart Expiry & Self-Destruct (`REQ-BRW-04`)
5. Mood & Vibe Search (`REQ-RET-03`)
6. Visual Color & Layout Search (`REQ-RET-04`)
7. Contradiction Detector (`REQ-SYN-03`)
8. Spatial Memory Map — the Astral Sea (`REQ-SYN-04`)
9. People Dossier Builder (`REQ-SYN-05`)
10. Serendipity Daily Shuffle (`REQ-SYN-06`)
11. Anti-Procrastination Micro-Step Splitter (`REQ-ACT-03`)

## Explicit exclusions (SRS §4) — never build these

1. Global OS clipboard / screen-region listener
2. Video & podcast timestamp clipper (YouTube/TikTok scraping)
3. Forward-by-email or Telegram bot bridge
4. Multi-turn "interrogate your vault" chatbot (single-shot cited answers ARE in scope)
5. Price-drop / ticket availability watcher
6. "Ghostwriter in your voice" essay/email generator (Compile outline/checklist/summary IS in scope)
7. Duplicate & evolution master-card merger

If a task seems to need one of these, stop and flag it instead of building it.

## Judge-first demo (REQ-DEMO-01/02)

The live URL opens straight into a **pre-seeded Guest Vault** with no sign-up. Within
15 seconds a judge must see mist decay, an ember-glowing expiring card, a contradiction
pair, a voice note with an EVP waveform, and the capture bar ready for input. Every
feature must degrade gracefully offline or when the AI quota is exhausted (NFR-04).
