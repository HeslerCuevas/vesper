# Asset Licenses & Provenance (NFR-07)

Every font, icon set, image, sound and seed asset in Vesper is listed here with its
license or provenance. Nothing third-party ships without an entry.

## Fonts (bundled in `app/assets/fonts/`, never fetched at runtime)

| Family | Use | License | Source |
|---|---|---|---|
| Source Serif 4 (4.005): Regular, Italic, and a derived Medium (500) | Wordmark; hero, card and drawer titles (Medium) | SIL OFL 1.1 (`app/assets/fonts/source_serif_4/OFL.txt`); "Source" is an Adobe reserved font name, so the fonts are bundled unmodified | [adobe-fonts/source-serif 4.005R](https://github.com/adobe-fonts/source-serif/releases/tag/4.005R), `source-serif-4.005_Desktop.zip`, `TTF/` |
| Inter 4.1: Regular, Medium, SemiBold | Body, excerpts, controls, timestamps | SIL OFL 1.1 (`app/assets/fonts/inter/OFL.txt`) | [rsms/inter v4.1 release](https://github.com/rsms/inter/releases/tag/v4.1), `extras/ttf/` |

The Medium face is a static instance cut with fontTools `varLib.instancer` from `VAR/SourceSerif4Variable-Roman.ttf` of the same release (wght 500, opsz 24; the 4.005R release ships no static Medium). Because "Source" is an Adobe Reserved Font Name and this file is a modified version, its internal names are `Vesper Serif Medium`; the OFL text ships beside it. SHA-256 prefix `7104573C4A18A65E`.

SHA-256 prefixes at import: Source Serif 4 (Nov 23, 2026) SourceSerif4-Regular
`E5A4EE6A3D87BB90`, SourceSerif4-It `9D2950A8F1DA66E2`; Inter-Regular `40D692FCE188E447`,
-Medium `97AD806F526E4154`, -SemiBold `78A843FADE9D4612`.

Retired on Nov 23, 2026 with the approved design reset: Newsreader and JetBrains Mono
(removed from the repository; there is no monospace text in the UI).

## Icons

| Set | License | Notes |
|---|---|---|
| Lucide via `lucide_icons_flutter` 4.0.3 (weight 300 set, 1.5 px stroke outline) | Package MIT (vqhapp); Lucide icons ISC | [pub.dev](https://pub.dev/packages/lucide_icons_flutter). Only `app/lib/theme/vesper_icons.dart` imports it. License text ships in the package and appears on the app's licenses page |

## Images and seed media

| Asset | Provenance |
|---|---|
| `app/assets/seed/media/boarding-pass.png`, `framing-receipt.png`, `trail-map.png` | Original. Drawn by `packages/vesper_core/tool/seed/media_writer.dart` from filled rectangles and rounded cards (wireframe "screenshots" with no text and no logos). Colors and shares in the card palette are measured from the pixels. No third-party image data. |
| `app/assets/seed/media/walk-home.wav`, `standup.wav`, `apartments.wav`, `brain-dump.wav`, `quiet-app-idea.wav` | Original. Synthesized by `synthVoiceWav` (sine tones with a syllable envelope, 8 kHz, 8-bit mono). They contain no speech and no recording of any person; the transcripts are hand-written text. They exist so the waveform, seek and Brain Dump slicing have real audio with real timing. |
| `app/assets/seed/guest_vault.json` | Original text. Written by us for this project, English only. All people (Marisol Vega, Teo Alvarez), places, shops, books and URLs are fictional; URLs use the reserved `.example` domain; no trademarks. The text is digested by the Seance Crew (Claude Haiku on Amazon Bedrock) and embedded with Titan Text Embeddings V2. Regenerate with `dart run tool/export_seed_source.dart` in `packages/vesper_core`, then `npm run seed` in `backend`. A test fails when the authored parts drift from the Dart source. |

## Sounds

All sounds are synthesized procedurally at runtime (`vesper_core` synth). No audio
files are shipped.
