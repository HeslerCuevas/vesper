# Spec 06 task 4.4: performance audit

What was audited and what changed. The profile-mode Chrome benchmark (`flutter drive --profile`) was not
run in this pass: the host had about 2 GB free. The numbers below are from `flutter test` on the CPU side
of the frame, and from counting rebuilds.

## Measured

| Check | Result |
|---|---|
| Astral Sea paint, 1,000 stars, pan and zoom (`test/fx/astral_paint_perf_test.dart`) | median 0.51 ms, p95 0.69 ms, the cached static layer recorded once |
| Capture surface while recording, 3 s with 30 ticks and 60 waveform samples (`capture_surface_test.dart`) | 0 rebuilds of the surface, at most 6 of the recording strip |
| Reduced-motion matrix (`test/a11y/reduced_motion_matrix_test.dart`) | all 8 surfaces, 2 sizes, 2 ways of asking, settle with no running ticker |

## Changed

- **Recording redraws only its strip.** The surface watched the whole capture state, so the elapsed time
  (10 per second) and the waveform (20 per second) rebuilt the text field and every button. It now watches
  only what it draws, the strip reads the time and the waveform itself, and the waveform sits in its own
  `RepaintBoundary`.
- **The dock repaints on its own.** The capture dock and the mist above it are one `RepaintBoundary`, so a
  moving waveform or a blinking cursor no longer repaints the page behind it.
- **Start-up runs side by side.** `main()` awaited settings, the media backend and two shader compiles one
  after another before the first frame. They are independent and now run together; the first frame waits for
  the slowest, not the sum.
- **A themed splash.** `web/index.html` paints the canvas colour and the wordmark from the first byte and
  `web/splash.js` removes it on Flutter's `flutter-first-frame` event, so there is no white flash while the
  engine loads. The CSP allows inline styles and no inline script, so the script is a file.

## Audited and left as it was

- Every animated layer already sits in its own `RepaintBoundary` (mist, embers, lantern, the Astral Sea, the
  threads, the ash dissolve), and cards share one cached `FragmentShader`.
- The new fades (`DockFade`, `TopFade`) are static gradients, not painters on the ambient clock.
- The stream rebuilds once every 30 s on the app clock; its list is lazy.

## Not done

Deferred imports for the Astral Sea and the Grimoire, font subsetting, and the profile-mode benchmark are
still open. They need a web build and a Chrome run on a machine with the memory for it.
