# Phase 1 performance check (spec 01 task 8.6, NFR-03)

**Result: not verified. The 55 FPS target was not demonstrated, and this environment cannot
demonstrate it.** The numbers below are a floor, measured with software rasterization.

## What was measured

200 cards (the 28-card Guest Vault plus 172 generated ones spread over about 220 days, so
most carry mist), the "All memories" tab, scrolled end to end and back at 1800 dp per
second for 12 seconds with the engine's own frame timings (`FrameTiming`). Release build,
`flutter build web --release --wasm`, headless Chrome 12-core Windows host, rasterized by
SwiftShader (no GPU). Run it yourself:

```
cd app
flutter build web --release --wasm --dart-define=VESPER_PERF=true
dart ../tool/perf/web_perf.dart build/web 1280x720
```

`--dart-define=VESPER_PERF_SCENE=baseline` swaps the stream for a plain list of 200
bordered boxes, to calibrate the environment. Both switches compile away in a normal build.

## Results

| Scene | Size | FPS (frames / s) | Frame p50 | Frame p95 | Frames over 16.7 ms |
|---|---|---|---|---|---|
| Baseline, 200 plain boxes | 1280x720 | 42.6 to 43.8 | 4.4 to 5.7 ms | 8.4 to 8.8 ms | 3 to 4 of about 520 |
| Stream, 200 cards | 1280x720 | 35.4 to 35.8 | 10.1 to 10.9 ms | 20.5 to 26.3 ms | 40 to 48 of about 430 (10%) |
| Stream, 200 cards | 1440x900 | 24.7 | 13.8 ms | 25.5 ms | 105 of 298 (35%) |

Build time p95 is about 15 ms and raster p95 about 12 ms for the stream; their medians are
1.4 ms and 3.7 ms. The slow frames are the ones where a new row of cards is built and drawn
for the first time.

## How to read it

- This host tops out near 43 FPS on a trivial list, so FPS measured here cannot reach 55 for
  anything. The stream reaches about 83% of that ceiling at 1280x720.
- Median frame cost is 10 ms, inside the 16.7 ms budget. About 90% of frames fit it at
  1280x720. At 1440x900 software raster cost grows with the pixel count and only 65% fit.
- Two cheap experiments changed nothing beyond the run-to-run noise (about 10%): replacing
  the `IntrinsicHeight` rows (35.1 to 35.2 FPS) and slowing the ambient clock from 30 to
  10 updates per second (31.9 to 32.5 FPS). Both were reverted. The cost is first-time
  construction and drawing of cards, not the equal-height rows or the mist animation.
- The mist shader is one shared instance. A test proves each card is drawn with its own
  intensity in one frame (`test/fx/fx_infrastructure_test.dart`).

## What still needs a person

Open a profile build on the reference laptop with a real GPU, scroll the 200-card stream and
read the performance overlay or DevTools (NFR-03). If it is under 55 FPS there, the
candidates are pre-building rows with a larger `cacheExtent`, caching laid-out text, and
dropping the per-card `RepaintBoundary` around the veil for cards at full prominence.
