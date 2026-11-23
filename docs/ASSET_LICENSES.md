# Asset Licenses & Provenance (NFR-07)

Every font, icon set, image, sound and seed asset in Vesper is listed here with its
license or provenance. Nothing third-party ships without an entry.

## Fonts (bundled in `app/assets/fonts/`, never fetched at runtime)

| Family | Use | License | Source |
|---|---|---|---|
| Newsreader (16pt optical size): Regular, Italic, Medium, SemiBold | Card headlines, section titles | SIL OFL 1.1 (`app/assets/fonts/newsreader/OFL.txt`) | [productiontype/Newsreader](https://github.com/productiontype/Newsreader) `master`, `fonts/static/ttf/` |
| Inter 4.1: Regular, Medium, SemiBold | Body, previews, UI controls | SIL OFL 1.1 (`app/assets/fonts/inter/OFL.txt`) | [rsms/inter v4.1 release](https://github.com/rsms/inter/releases/tag/v4.1), `extras/ttf/` |
| JetBrains Mono 2.304: Regular, Medium | Metadata stamps, timestamps, weather | SIL OFL 1.1 (`app/assets/fonts/jetbrains_mono/OFL.txt`) | [JetBrains/JetBrainsMono v2.304 release](https://github.com/JetBrains/JetBrainsMono/releases/tag/v2.304), `fonts/ttf/` |

SHA-256 prefixes at import (Nov 23, 2026): Newsreader16pt-Regular `0636887C9F72F77C`,
-Italic `292646CBB9481535`, -Medium `EE2F66EE4C6C313A`, -SemiBold `9E29BAD1D5022C1A`;
Inter-Regular `40D692FCE188E447`, -Medium `97AD806F526E4154`, -SemiBold `78A843FADE9D4612`;
JetBrainsMono-Regular `A0BF60EF0F83C5ED`, -Medium `31C92D01A8A08528`.

## Icons

| Set | License | Notes |
|---|---|---|
| Material Symbols (via Flutter `Icons`) | Apache 2.0 | Bundled with the Flutter SDK |

## Images and seed media

| Asset | Provenance |
|---|---|
| _added in spec 01 task 9.2_ | |

## Sounds

All sounds are synthesized procedurally at runtime (`vesper_core` synth). No audio
files are shipped.
