---
inclusion: always
---

# Technology Stack & Code Quality

## Platforms

- **Flutter 3.50 / Dart 3.14**, one codebase for:
  - **Web** (responsive desktop + mobile browsers): `flutter build web --wasm`, which
    falls back to CanvasKit automatically on browsers without WasmGC.
  - **Android** APK, released through GitHub Releases.
  - **iOS-ready**: no platform code that blocks iOS. CI proves it with
    `flutter build ios --no-codesign` on a macOS runner.
- Windows/macOS/Linux desktop targets are not deliverables. Don't add code for them.

## Client packages (approved list — ask before adding others)

| Concern | Package |
|---|---|
| State management | `flutter_riverpod` 3, providers written by hand (no `riverpod_generator` codegen, to keep `build_runner` light) |
| Routing | `go_router` (`StatefulShellRoute` for the main sections) |
| Models | `freezed` + `json_serializable` |
| Local storage | `drift` + `drift_flutter` (SQLite on mobile, WASM + OPFS/IndexedDB on web), FTS5 |
| HTTP | `http` |
| Audio recording | `record` (amplitude stream feeds the live EVP waveform) |
| Audio playback with seek | `just_audio` only (`audioplayers` is removed; `ClippingAudioSource` plays Brain Dump slices) |
| Location | `geolocator` |
| Local notifications (mobile) | `flutter_local_notifications` |
| Files and paste | `file_picker`; web paste and drop through `package:web` DOM listeners (no `super_clipboard` / `desktop_drop`) |
| Web interop | `package:web` + `dart:js_interop` (Web Audio, Notifications API) |
| Icons | `lucide_icons_flutter` (weight 300 = 1.5 px stroke), imported only by `app/lib/theme/vesper_icons.dart` |
| Testing | `flutter_test`, `test`, `kiri_check` (PBT), `mocktail` |

Never use `google_fonts` runtime fetching. Fonts are bundled assets.

## Backend (`backend/`)

- AWS CDK v2 in TypeScript, one stack `VesperStack`.
- Lambda on Node.js 22 (TypeScript, esbuild bundling), HTTP API Gateway.
- Bedrock Converse API: Claude Haiku 4.5 for per-card agents, Claude Sonnet 4.5 for
  synthesis, Compile and contradiction judgment. Titan Text Embeddings V2 at 512 dims.
  Model IDs come from environment config, never hardcoded in handlers.
- Amazon Transcribe batch jobs for word-level timestamps. S3 for media.
  DynamoDB for digestion jobs and per-IP quotas (TTL on every item).
- `zod` validates every request and every model output against `contracts/`.

## Dart code quality

- `analysis_options.yaml` uses `package:flutter_lints` plus
  `strict-casts`, `strict-inference` and `strict-raw-types`. Zero analyzer warnings.
- `dart format` on every file. Line length 100.
- Pure domain logic (decay, expiry, slicing, task reducer, thread graph, scheduler,
  search scoring, color matching, date resolution) lives in `packages/vesper_core` with
  **no Flutter imports**, so it runs under `dart test` and inside the MCP server.
- Widgets never call the network or the database directly. They read Riverpod
  providers, which call repositories.
- Use `Clock` injection (`package:clock`) for every time-dependent function so PBT can
  drive time.
- No `print` in app code. Use a small logger that is silent in release builds.

## TypeScript code quality

- `strict: true`, `noUncheckedIndexedAccess: true`, ESLint with the TypeScript rules.
- No `any` in handlers. Model outputs are parsed with zod before use.

## Network note for this dev machine

`flutter` is a `.bat` on Windows, so cmd eats `^` in arguments:
`flutter pub add drift:^2.35.4` silently pins `drift: 2.35.4`. Run `flutter pub add <name>`
without a version (pub writes `^latest`), or edit `pubspec.yaml` by hand.

Before any `pub add` / `pub upgrade`, run `dart tool/normalize_lockfiles.dart --mirror`
(lockfiles committed with pub.dev URLs otherwise conflict with the mirror).

pub.dev and Google endpoints reset TLS on the developer's network. Until that's fixed,
run pub commands with `PUB_HOSTED_URL=https://pub.flutter-io.cn` set for the command
only. Never commit that setting, and never set it in GitHub Actions (CI uses pub.dev).

Pub writes the mirror URL into every `pubspec.lock` it touches. Before committing a
lockfile, run `dart tool/normalize_lockfiles.dart`, which rewrites the mirror URLs back
to `https://pub.dev` (the archives and their sha256 hashes are identical).

GitHub Credential Manager on this machine holds two GitHub accounts, so pushes must name
the account: `git -c credential.username=HeslerCuevas push origin develop`.
