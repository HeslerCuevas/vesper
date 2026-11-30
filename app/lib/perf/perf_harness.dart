import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../app/providers.dart';
import '../app/router.dart';
import '../features/astral/astral_providers.dart';
import '../features/stream/stream_providers.dart';
import '../theme/vesper_colors.dart';

/// Build with `--dart-define=VESPER_PERF=true` to run the scroll benchmark (spec 01 task
/// 8.6, NFR-03). Off by default, so the whole file is dead code in a normal build.
const bool vesperPerf = bool.fromEnvironment('VESPER_PERF');

/// Seconds the benchmark scrolls for, `--dart-define=VESPER_PERF_SECONDS=20`.
const int _seconds = int.fromEnvironment('VESPER_PERF_SECONDS', defaultValue: 12);

/// Cards in the vault during the benchmark, seed cards included.
const int _cardTarget = int.fromEnvironment('VESPER_PERF_CARDS', defaultValue: 200);

const _words = [
  'harbor',
  'kitchen',
  'letter',
  'window',
  'river',
  'draft',
  'lantern',
  'orchard',
  'station',
  'notebook',
  'morning',
  'bridge',
  'recipe',
  'garden',
  'train',
  'quiet',
  'thunder',
  'ledger',
  'postcard',
  'shelf',
  'ferry',
  'clock',
  'market',
  'winter',
];

/// Tops the vault up to [_cardTarget] cards spread over about 220 days, so most of them
/// carry mist. Every seventh is a voice note, every eleventh is pinned.
Future<int> seedPerfCards(ProviderContainer container) async {
  final repo = container.read(cardRepositoryProvider);
  final have = await repo.count();
  final random = math.Random(7);
  final now = clock.now().toUtc();
  var added = 0;
  for (var i = have; i < _cardTarget; i++) {
    String sentence(int n) =>
        List.generate(n, (_) => _words[random.nextInt(_words.length)]).join(' ');
    final at = now.subtract(Duration(hours: (i * 26) + random.nextInt(20)));
    final voice = i % 7 == 0;
    final body = sentence(24 + random.nextInt(18));
    await repo.upsert(
      MemoryCard(
        id: 'perf_$i',
        createdAt: at,
        lastInteractedAt: at,
        isPinned: i % 11 == 0,
        rawInputs: [RawInput(id: 'perf_${i}_t', kind: Modality.text, order: 0, text: body)],
        modalities: [Modality.text, if (voice) Modality.audio],
        digestion: const Digestion(status: DigestionStatus.indexed, mode: DigestionMode.local),
        headline: 'Perf ${sentence(3)}',
        // The map needs something to cluster by: the hash embedding of the text, and a tag.
        embedding: perfScene == 'astral' ? HashEmbedding.forText(body) : null,
        topicTags: perfScene == 'astral' ? [_words[i % _words.length]] : const [],
        contextStamp: const ContextStamp(
          dayOfWeek: DayOfWeek.mon,
          timeOfDay: '10:00',
          utcOffsetMinutes: 0,
        ),
      ),
    );
    added++;
  }
  return added;
}

/// Scrolls the stream end to end and back for [_seconds], recording the engine's own
/// frame timings, then logs one summary line starting with `VESPER_PERF_RESULT`.
class PerfRun {
  PerfRun(this.container);

  /// `null` for the baseline scene, which has no vault.
  final ProviderContainer? container;
  final List<FrameTiming> _timings = [];
  late final Stopwatch _clock;

  Future<void> start() async {
    if (container != null && perfScene == 'astral') return _driveAstral();
    container?.read(streamTabProvider.notifier).select(StreamTab.all);
    // Let the first frames, the lazy list and the shader warm up before measuring.
    await Future<void>.delayed(const Duration(seconds: 4));
    final position = _findScrollPosition();
    if (position == null) {
      debugPrint('VESPER_PERF_RESULT {"error":"no vertical scrollable found"}');
      return;
    }
    SchedulerBinding.instance.addTimingsCallback(_timings.addAll);
    _clock = Stopwatch()..start();
    var direction = 1.0;
    var last = Duration.zero;

    final done = Completer<void>();
    void tick(Duration stamp) {
      if (_clock.elapsed > Duration(seconds: _seconds)) {
        done.complete();
        return;
      }
      final dt = (stamp - last).inMicroseconds / Duration.microsecondsPerSecond;
      last = stamp;
      // 1800 dp per second: a fast flick, so many cards enter and leave every second.
      final next = position.pixels + direction * 1800 * math.min(dt, 0.05);
      if (next >= position.maxScrollExtent) direction = -1;
      if (next <= 0) direction = 1;
      position.jumpTo(next.clamp(0, position.maxScrollExtent));
      SchedulerBinding.instance.scheduleFrameCallback(tick);
    }

    SchedulerBinding.instance.scheduleFrameCallback(tick);
    await done.future;
    _report(position.maxScrollExtent);
  }

  /// The Astral Sea benchmark (spec 04, task 9.4): opens the map, waits for the layout, then
  /// drags the map around a circle and zooms in and out with the wheel for [_seconds], with
  /// real pointer events, so the numbers are those of a hand on the map.
  Future<void> _driveAstral() async {
    debugPrint('VESPER_PERF_STEP seeded, opening the Astral Sea');
    container!.read(routerProvider).go('/astral');
    // The vault is seeded and the layout is computed in slices on the web: give it time.
    final laidOut = Stopwatch()..start();
    while (laidOut.elapsed < const Duration(seconds: 90) &&
        container!.read(astralSceneProvider) == null) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    final scene = container!.read(astralSceneProvider);
    debugPrint(
      'VESPER_PERF_STEP layout ready after ${laidOut.elapsed.inMilliseconds} ms: '
      '${scene?.length} stars, ${scene?.clusters.length} constellations, '
      'fallback=${scene?.fallback}',
    );
    await Future<void>.delayed(const Duration(seconds: 4));
    final view = ui.PlatformDispatcher.instance.views.first;
    final size = view.physicalSize / view.devicePixelRatio;
    final center = Offset(size.width / 2, size.height * 0.6);
    final binding = GestureBinding.instance;
    const device = 7;
    binding.handlePointerEvent(
      PointerAddedEvent(kind: PointerDeviceKind.mouse, device: device, position: center),
    );
    binding.handlePointerEvent(
      PointerDownEvent(
        kind: PointerDeviceKind.mouse,
        device: device,
        position: center,
        buttons: kPrimaryMouseButton,
      ),
    );
    SchedulerBinding.instance.addTimingsCallback(_timings.addAll);
    _clock = Stopwatch()..start();
    var frame = 0;
    var zoomIn = true;
    final done = Completer<void>();
    var at = center;
    void tick(Duration stamp) {
      if (_clock.elapsed > Duration(seconds: _seconds)) {
        done.complete();
        return;
      }
      frame++;
      final seconds = _clock.elapsed.inMicroseconds / Duration.microsecondsPerSecond;
      final next = center + Offset(math.cos(seconds * 1.6) * 140, math.sin(seconds * 1.6) * 90);
      binding.handlePointerEvent(
        PointerMoveEvent(
          kind: PointerDeviceKind.mouse,
          device: device,
          position: next,
          delta: next - at,
          buttons: kPrimaryMouseButton,
        ),
      );
      at = next;
      // A wheel notch every half second, six in and then six out.
      if (frame % 30 == 0) {
        binding.handlePointerEvent(
          PointerScrollEvent(
            kind: PointerDeviceKind.mouse,
            device: device,
            position: next,
            scrollDelta: Offset(0, zoomIn ? -110 : 110),
          ),
        );
        if (frame % 180 == 0) zoomIn = !zoomIn;
      }
      SchedulerBinding.instance.scheduleFrameCallback(tick);
    }

    SchedulerBinding.instance.scheduleFrameCallback(tick);
    await done.future;
    binding.handlePointerEvent(
      PointerUpEvent(kind: PointerDeviceKind.mouse, device: device, position: at),
    );
    _report(0);
  }

  ScrollPosition? _findScrollPosition() {
    ScrollPosition? found;
    void visit(Element element) {
      if (found != null) return;
      if (element is StatefulElement && element.state is ScrollableState) {
        final s = element.state as ScrollableState;
        if (s.position.axis == Axis.vertical && s.position.maxScrollExtent > 1000) {
          found = s.position;
          return;
        }
      }
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    return found;
  }

  void _report(double extent) {
    double ms(Duration d) => d.inMicroseconds / 1000;
    final totals = [for (final t in _timings) ms(t.totalSpan)]..sort();
    final build = [for (final t in _timings) ms(t.buildDuration)]..sort();
    final raster = [for (final t in _timings) ms(t.rasterDuration)]..sort();
    double pct(List<double> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];
    final seconds = _clock.elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final over = totals.where((t) => t > 16.7).length;
    String f(double v) => v.toStringAsFixed(2);
    debugPrint(
      'VESPER_PERF_RESULT {"scene":"${container == null
          ? 'baseline'
          : perfScene == 'astral'
          ? 'astral'
          : 'stream'}",'
      '"cards":${container?.read(allCardsProvider).value?.length ?? _cardTarget},'
      '"seconds":${f(seconds)},"frames":${_timings.length},'
      '"fps":${f(_timings.length / seconds)},'
      '"totalMs":{"p50":${f(pct(totals, .5))},"p95":${f(pct(totals, .95))},"p99":${f(pct(totals, .99))},"max":${f(pct(totals, 1))}},'
      '"buildMs":{"p50":${f(pct(build, .5))},"p95":${f(pct(build, .95))}},'
      '"rasterMs":{"p50":${f(pct(raster, .5))},"p95":${f(pct(raster, .95))}},'
      '"over16_7ms":$over,"scrollExtent":${f(extent)}}',
    );
  }
}

/// `--dart-define=VESPER_PERF_SCENE=baseline` scrolls this plain list instead of the
/// stream: 200 rounded, bordered boxes with three lines of text and nothing else. It
/// calibrates the environment, so the stream's numbers can be read against what the same
/// browser does with the cheapest realistic list.
const String perfScene = String.fromEnvironment('VESPER_PERF_SCENE');

class PerfBaselineApp extends StatelessWidget {
  const PerfBaselineApp({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: VesperColors.canvas,
      child: ListView.builder(
        padding: const EdgeInsets.all(40),
        itemCount: _cardTarget,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: VesperColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VesperColors.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Baseline card $i. A plain box with three lines of text, a border and '
                'rounded corners, for calibrating the browser before reading the stream.',
                maxLines: 3,
                style: const TextStyle(
                  color: VesperColors.textSecondary,
                  fontSize: 14,
                  height: 1.65,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
