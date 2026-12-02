---
inclusion: always
---

# Kiroween 2026 Compliance (disqualification prevention)

| ID | Rule | How we comply |
|---|---|---|
| HACK-01 | New project built during the submission period (Oct 30, 2026 9:00 AM PT – **Dec 4, 2026 2:00 PM PT**) | All history lives in this repo, starting Nov 2026. No code copied from earlier projects. |
| HACK-02 | Public **GitHub** repo with all source, assets, `.env.example` and setup instructions | `github.com/HeslerCuevas/vesper`, switched to public before submission. `README.md` holds setup and run steps. |
| HACK-03 | Open-source license at the root | The root `LICENSE` is the GNU AGPL-3.0, which GitHub detects. Never replace it. |
| HACK-04 | Populated `/.kiro` with specs, hooks, steering, custom agents and MCP config | **Never** add `.kiro` or any subdirectory to `.gitignore`. The `gitignore-kiro-guard` hook enforces this. |
| HACK-05 | Public URL that runs free of charge for judges through the judging period (Dec 16, 2026 – Jan 29, 2027) | Static Flutter web on S3 + CloudFront, a stateless backend, and a local-first Guest Vault, so nothing pauses or expires. AI quota exhaustion falls back to local digestion. |
| HACK-06 | English only | All UI copy, docs, captions and write-ups are in English. |
| HACK-07 | Public YouTube demo video **under 3 minutes**, real app, no unlicensed music or trademarks | Script lives in `docs/submission/DEMO_SCRIPT.md`. Audio is procedural or silent. |

## Asset and copyright rules (NFR-07)

- Fonts: Source Serif 4 and Inter (SIL OFL), bundled as assets with their
  license files. Never fetch fonts at runtime.
- Icons: Lucide outline icons through `lucide_icons_flutter` (MIT, wrapping ISC Lucide),
  1.5 px stroke only, or original SVGs. No Material or filled icons, no emojis.
- Sounds: synthesized procedurally at runtime. No audio files from third parties.
- Demo images: generated or authored by us (SVG/PNG from code) or CC0 with attribution
  recorded in `docs/ASSET_LICENSES.md`.
- No third-party trademarks or logos in UI, seed data or the video.

## Bonus prize obligations

- **Best Kiro Crew App:** a separate public repo `HeslerCuevas/vesper-crew` (same
  GitHub account) with a write-up of the crew's features.
- **Best Student Project:** LinkedIn, student email, degree/year and school name ready
  at submission.
- **Bonus Blog:** a public post on Dev.to, Hashnode or Medium that states it was written
  for the Kiroween 2026 hackathon.
- **Social Blitz:** a public post that **begins with** `#KiroweenHackathon26`, with
  original Kiro insights and app visuals.

## Key dates

- **Dec 1, 2026, 12:00 PM PT** — Kiro credits request deadline.
- **Dec 4, 2026, 2:00 PM PT** (6:00 PM AST) — hard submission deadline, no extensions.
- Dec 16, 2026 – Jan 29, 2027 — judging. The live URL must stay up.
