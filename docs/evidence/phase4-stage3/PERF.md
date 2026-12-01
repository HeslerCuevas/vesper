# Astral Sea frame timing (spec 04 task 9.4, NFR-03)

**Result: not verified at 55 FPS. This host cannot show it.** What was measured is a floor, taken
with software rasterization. The numbers below say how far the map is from the budget and where
the time goes.

## What was measured

A vault of 1,000 cards (seeded with hash embeddings and one tag each, so the layout makes real
constellations), the Astral Sea open, a mouse drag around a circle and a wheel zoom in and out
(six notches each way) for 14 seconds, driven with real pointer events. Release build,
`flutter build web --release --wasm`, headless Chrome on a 12-core Windows host, rasterized by
SwiftShader (no GPU). Frame timings come from the engine's own `FrameTiming`.

```
cd app
flutter build web --release --wasm --dart-define=VESPER_PERF=true \
  --dart-define=VESPER_PERF_SCENE=astral --dart-define=VESPER_PERF_CARDS=1000
dart ../tool/perf/web_perf.dart build/web 1280x720
```

Seeding 1,000 cards in the browser takes a few minutes, so the tool now waits up to 420 s.

## Results

| What | Value |
|---|---|
| Layout of 1,000 memories on the web (4 ms slices, main thread) | 2.5 s from opening the map, 12 constellations, no fallback |
| Layout of 1,000 memories in the VM, one go | 207 ms (`packages/vesper_core/tool/bench_layout.dart`) |
| Frames drawn | 405 in 14.0 s (28.9 FPS) |
| Frame total p50, p95, p99, max | 11.9, 23.3, 29.6, 71.9 ms |
| Build p50, p95 | 0.9, 1.3 ms |
| Raster p50, p95 | 10.7, 22.1 ms |
| Frames over 16.7 ms | 98 of 405 (24%) |
| CPU time to record a frame's commands (VM, `test/fx/astral_paint_perf_test.dart`) | median 0.52 ms, p95 0.71 ms, static layer recorded once in 120 frames |

An earlier build drew each constellation as its own radial gradient. Moving to one cached 128 px
soft disc scaled to every hull took frames over 16.7 ms from 131 of 434 to 46 of 473 on a
smaller test of the same scene.

## How to read it

- The CPU side is small. Building and recording a frame costs about 1 ms, and panning does not
  record the star, thread and seal layer again (a test pins that).
- The time is raster time. SwiftShader fills pixels on the CPU. The earlier phase 1 check
  (`docs/evidence/phase1/PERF.md`) found this host tops out near 43 FPS on a plain list of 200
  bordered boxes, so 55 FPS cannot be reached here by anything. The map reaches about 67% of that
  ceiling.
- The 1,000 stars, about 1,000 hairlines and 2,000 threads are two path draws and 1,000 circles
  per frame, replayed from a `Picture`. Constellation pulses cost one image blit each.

## What still needs a person

Open a profile build on the reference laptop with a real GPU, load the Guest Vault plus a
1,000-card vault (`VESPER_PERF_CARDS=1000`) and drag and zoom the map for a few seconds while the
Performance overlay is on. Frame times over 16.7 ms should be rare there.
