import 'dart:io';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/playback/audio_player_service.dart';
import 'package:vesper/features/playback/evp_painter.dart';
import 'package:vesper/features/playback/evp_player.dart';
import 'package:vesper/features/playback/segment_labels.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/fake_audio_backend.dart';
import '../support/golden_support.dart';
import '../support/test_audio.dart';

/// Spec 03 tasks 3.3 to 3.5: the EVP waveform, tap to seek, Brain Dump fracture lines and
/// segment labels, and the transcript that follows the playing line.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);
final _at = DateTime(2025, 11, 19, 20);

void evp(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

Finder inPane(Finder finder) => find.descendant(of: find.byType(InspectionView), matching: finder);

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// A 3 minute Brain Dump of three topics (and one-line transcripts) over a real WAV, plus
/// the master's children.
Future<List<MemoryCard>> brainDump(MediaStore media) async {
  final stored = await media.put(burstWav(), mime: 'audio/wav', durationSec: 180);
  RawInput voice(String id) => RawInput(
    id: '${id}_r0',
    kind: Modality.audio,
    order: 0,
    mediaId: stored.id,
    mime: 'audio/wav',
    durationSec: 180,
  );
  const lines = [
    TranscriptSegment(text: 'First I need to plan the morning.', startSec: 2, endSec: 20),
    TranscriptSegment(text: 'Then the coffee order.', startSec: 20, endSec: 41),
    TranscriptSegment(text: 'Now the trip to Lisbon.', startSec: 42, endSec: 60),
    TranscriptSegment(text: 'Flights are cheaper on Tuesday.', startSec: 60, endSec: 74),
    TranscriptSegment(text: 'And the budget worries me.', startSec: 75, endSec: 120),
  ];
  MemoryCard child(int i, String title, double from, double to, List<TranscriptSegment> segs) =>
      makeCard(
        'bd_b$i',
        createdAt: _at.subtract(Duration(minutes: 10 + i)),
        headline: title,
        voice: true,
      ).copyWith(
        rawInputs: [voice('bd_b$i')],
        brainDumpParentId: 'bd',
        audioSlice: AudioSlice(startSec: from, endSec: to),
        transcriptSegments: segs,
      );
  return [
    makeCard(
      'bd',
      createdAt: _at,
      headline: 'Walk and talk',
      voice: true,
    ).copyWith(rawInputs: [voice('bd')], transcriptSegments: lines),
    child(0, 'Morning plan', 0, 42, lines.sublist(0, 2)),
    child(1, 'Trip planning', 42, 75, lines.sublist(2, 4)),
    child(2, 'Money worries', 75, 180, lines.sublist(4)),
  ];
}

Future<FakeAudioBackend> pumpBrainDump(WidgetTester tester, {String open = 'Walk and talk'}) async {
  final backend = FakeAudioBackend();
  final db = memoryDatabase();
  await tester.runAsync(() async {
    final media = MediaStore(db);
    await storeAll(CardRepository(db, media), await brainDump(media));
  });
  await pumpVesper(
    tester,
    database: db,
    overrides: [audioBackendProvider.overrideWithValue(backend)],
  );
  await settle(tester);
  ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
      .read(streamTabProvider.notifier)
      .select(StreamTab.all);
  await settle(tester);
  tester.view.physicalSize = const Size(1440, 2400);
  await settle(tester);
  await tester.tap(find.widgetWithText(IndexCard, open));
  await settle(tester);
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 200));
  return backend;
}

void main() {
  setUpAll(useTolerantGoldens);

  group('EvpGeometry', () {
    test('bars are 2 dp wide with a 3 dp gap', () {
      expect(EvpGeometry.barWidth, 2);
      expect(EvpGeometry.gap, 3);
      expect(EvpGeometry.barCountFor(5 * 10 - 3), 10);
      expect(EvpGeometry.barCountFor(47), 10);
      expect(EvpGeometry.barCountFor(46), 9);
      expect(EvpGeometry.barCountFor(1), 0);
      expect(EvpGeometry.barCountFor(double.infinity), 0);
      expect(EvpGeometry.usedWidth(10), 47);
      expect(EvpGeometry.usedWidth(0), 0);
    });

    test('resampling keeps the loudest value of each bin', () {
      expect(EvpGeometry.resample([0.1, 0.9, 0.2, 0.3], 2), [0.9, 0.3]);
      expect(EvpGeometry.resample([0.5], 4), [0.5, 0.5, 0.5, 0.5]);
      expect(EvpGeometry.resample(const [], 4), isEmpty);
      expect(EvpGeometry.resample([0.4, 0.4], 0), isEmpty);
      final wide = EvpGeometry.resample([for (var i = 0; i < 400; i++) i / 400], 60);
      expect(wide, hasLength(60));
      expect(wide.last, closeTo(1, 0.01));
    });

    test(
      'a tap maps to a time continuously: within 0.25 s of the finger for a minute of audio',
      () {
        for (final width in [320.0, 480.0, 640.0]) {
          final used = EvpGeometry.usedWidth(EvpGeometry.barCountFor(width));
          for (var dx = 0.0; dx <= width; dx += 7.3) {
            final seconds = EvpGeometry.fractionAt(dx, width) * 60;
            final under = math.min(dx, used) / used * 60;
            expect((seconds - under).abs(), lessThanOrEqualTo(0.25), reason: 'width $width dx $dx');
          }
        }
        expect(EvpGeometry.fractionAt(-20, 300), 0);
        expect(EvpGeometry.fractionAt(9999, 300), 1);
      },
    );
  });

  group('EvpPainter is flat', () {
    test('no glow, no blur and no shadow anywhere in the waveform code', () {
      final source = [
        'lib/features/playback/evp_painter.dart',
        'lib/features/playback/evp_player.dart',
      ].map((f) => File(f).readAsStringSync().toLowerCase()).join('\n');
      for (final banned in ['maskfilter', 'imagefilter', 'blur', 'shadow', 'glow']) {
        // The words may only appear in comments that forbid them.
        final lines = source.split('\n').where((l) => l.contains(banned));
        expect(lines.every((l) => l.trimLeft().startsWith('//')), isTrue, reason: banned);
      }
    });

    testWidgets('bars, progress and fracture lines match the recorded picture', (tester) async {
      tester.view
        ..physicalSize = const Size(400, 300)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final peaks = [
        for (var i = 0; i < 120; i++) 0.15 + 0.85 * (0.5 + 0.5 * math.sin(i / 5)).abs(),
      ];
      Widget scene(double progress, List<double> fractures) => Container(
        width: 400,
        color: VesperColors.surface,
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 56,
          child: CustomPaint(
            painter: EvpPainter(peaks: peaks, progress: progress, fractures: fractures),
          ),
        ),
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              RepaintBoundary(key: const ValueKey('rest'), child: scene(0, const [])),
              RepaintBoundary(key: const ValueKey('played'), child: scene(0.4, const [])),
              RepaintBoundary(
                key: const ValueKey('fractured'),
                child: scene(0.7, const [0.3, 0.62]),
              ),
            ],
          ),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('rest')),
        matchesGoldenFile('goldens/evp_rest.png'),
      );
      await expectLater(
        find.byKey(const ValueKey('played')),
        matchesGoldenFile('goldens/evp_played.png'),
      );
      await expectLater(
        find.byKey(const ValueKey('fractured')),
        matchesGoldenFile('goldens/evp_fractured.png'),
      );
    });

    test('repaints only when what it draws changes', () {
      final a = EvpPainter(peaks: const [0.1, 0.2], progress: 0.3, fractures: const [0.5]);
      expect(
        a.shouldRepaint(EvpPainter(peaks: const [0.1, 0.2], progress: 0.3, fractures: const [0.5])),
        isFalse,
      );
      expect(
        a.shouldRepaint(EvpPainter(peaks: const [0.1, 0.2], progress: 0.4, fractures: const [0.5])),
        isTrue,
      );
      expect(
        a.shouldRepaint(EvpPainter(peaks: const [0.1, 0.3], progress: 0.3, fractures: const [0.5])),
        isTrue,
      );
      expect(a.shouldRepaint(EvpPainter(peaks: const [0.1, 0.2], progress: 0.3)), isTrue);
    });
  });

  group('segment labels', () {
    test('every segment gets a label when there is room, on the first row', () {
      final placed = placeSegmentLabels(const [
        SegmentLabelRequest(startFraction: 0, textWidth: 80),
        SegmentLabelRequest(startFraction: 0.4, textWidth: 90),
        SegmentLabelRequest(startFraction: 0.7, textWidth: 60),
      ], trackWidth: 400);
      expect(placed.map((p) => p.index), [0, 1, 2]);
      expect(placed.map((p) => p.row), everyElement(0));
      expect(placed[1].left, 160);
    });

    test('a label that would collide moves to the second row, then is left out', () {
      final crowded = placeSegmentLabels(const [
        SegmentLabelRequest(startFraction: 0, textWidth: 120),
        SegmentLabelRequest(startFraction: 0.1, textWidth: 120),
        SegmentLabelRequest(startFraction: 0.2, textWidth: 120),
      ], trackWidth: 400);
      expect(crowded.map((p) => (p.index, p.row)), [(0, 0), (1, 1)]);
    });

    test('no two labels on a row ever overlap, whatever the segments are', () {
      final random = math.Random(7);
      for (var round = 0; round < 300; round++) {
        final starts = List<double>.generate(random.nextInt(9) + 1, (_) => random.nextDouble())
          ..sort();
        final placed = placeSegmentLabels([
          for (final s in starts)
            SegmentLabelRequest(startFraction: s, textWidth: 20 + random.nextDouble() * 160),
        ], trackWidth: 100 + random.nextDouble() * 500);
        for (final a in placed) {
          expect(a.left, greaterThanOrEqualTo(0));
          for (final b in placed.where((b) => b.index > a.index && b.row == a.row)) {
            expect(b.left, greaterThanOrEqualTo(a.right), reason: 'round $round');
          }
        }
      }
    });

    test('a label cut to a stub at the right edge is dropped', () {
      final placed = placeSegmentLabels(const [
        SegmentLabelRequest(startFraction: 0.97, textWidth: 100),
      ], trackWidth: 400);
      expect(placed, isEmpty);
    });
  });

  group('transcript line', () {
    const lines = [
      TranscriptSegment(text: 'a', startSec: 2, endSec: 5),
      TranscriptSegment(text: 'b', startSec: 5, endSec: 9),
      TranscriptSegment(text: 'c', startSec: 12, endSec: 15),
    ];
    test('is the last line that has started, and none before the first or when idle', () {
      expect(activeSegmentIndex(lines, null), -1);
      expect(activeSegmentIndex(lines, 0), -1);
      expect(activeSegmentIndex(lines, 2), 0);
      expect(activeSegmentIndex(lines, 5), 1);
      expect(activeSegmentIndex(lines, 10), 1, reason: 'a pause keeps the line lit');
      expect(activeSegmentIndex(lines, 12.01), 2);
      expect(activeSegmentIndex(const [], 3), -1);
    });
  });

  group('tap to seek', () {
    testWidgets('a tap on the waveform reports the fraction under the finger', (tester) async {
      double? tapped;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 480,
              child: EvpWaveformView(peaks: const [0.5, 1, 0.2], onSeek: (f) => tapped = f),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(EvpWaveformView));
      await tester.tapAt(box.topLeft + const Offset(240, 20));
      final used = EvpGeometry.usedWidth(EvpGeometry.barCountFor(480));
      expect(tapped, closeTo(240 / used, 1e-6));
      // A minute of audio: within 0.25 s of where the finger was.
      expect((tapped! * 60 - 240 / used * 60).abs(), lessThan(0.25));
      await tester.tapAt(box.topLeft + const Offset(0, 20));
      expect(tapped, 0);
      await tester.tapAt(box.topLeft + const Offset(479, 20));
      expect(tapped, 1);
    });
  });

  group('Brain Dump master in the drawer', () {
    evp('draws a fracture line at each topic boundary and labels each segment', (tester) async {
      await pumpBrainDump(tester);
      final painters = tester
          .widgetList<CustomPaint>(inPane(find.byType(CustomPaint)))
          .map((p) => p.painter)
          .whereType<EvpPainter>()
          .toList();
      expect(painters, hasLength(1));
      // The first topic starts at 0, so only the two later boundaries are drawn.
      expect(painters.single.fractures, [42 / 180, 75 / 180]);
      for (final title in ['Morning plan', 'Trip planning', 'Money worries']) {
        expect(inPane(find.text(title)), findsOneWidget, reason: title);
      }
    });

    evp('tapping a segment label plays the recording from that segment\'s exact start', (
      tester,
    ) async {
      final backend = await pumpBrainDump(tester);
      await tester.tap(inPane(find.text('Trip planning')));
      await settle(tester);
      expect(backend.calls, ['load', 'seek:42000', 'play']);
      expect(backend.loaded!.isClipped, isFalse, reason: 'the master plays on past the segment');

      backend.calls.clear();
      await tester.tap(inPane(find.text('Money worries')));
      await settle(tester);
      expect(backend.calls, ['seek:75000', 'play'], reason: 'already loaded: just a seek');
    });

    evp('the transcript lights the line playing and a tap on a line seeks to its start', (
      tester,
    ) async {
      final backend = await pumpBrainDump(tester);
      Color? rule(int i) => tester
          .widget<Container>(
            find
                .descendant(
                  of: find.byKey(ValueKey('transcript_$i')),
                  matching: find.byType(Container),
                )
                .first,
          )
          .color;
      expect(inPane(find.text('Flights are cheaper on Tuesday.')), findsOneWidget);
      expect(rule(0), Colors.transparent, reason: 'nothing plays yet');

      await tester.tap(inPane(find.text('Then the coffee order.')));
      await settle(tester);
      expect(backend.calls, ['load', 'seek:20000', 'play']);
      backend.positionsController.add(const Duration(seconds: 21));
      await settle(tester);
      expect(rule(1), VesperColors.accent);
      expect(rule(0), Colors.transparent);

      backend.positionsController.add(const Duration(seconds: 62));
      await settle(tester);
      expect(rule(3), VesperColors.accent);
      expect(rule(1), Colors.transparent);
    });

    evp('a child plays only its slice, with its own transcript and no fracture lines', (
      tester,
    ) async {
      final backend = await pumpBrainDump(tester, open: 'Trip planning');
      expect(
        tester
            .widgetList<CustomPaint>(inPane(find.byType(CustomPaint)))
            .map((p) => p.painter)
            .whereType<EvpPainter>()
            .single
            .fractures,
        isEmpty,
      );
      expect(inPane(find.text('Now the trip to Lisbon.')), findsOneWidget);
      expect(inPane(find.text('First I need to plan the morning.')), findsNothing);

      await tester.tap(inPane(find.text('Play this part')));
      await settle(tester);
      expect(backend.loaded!.clipStart, const Duration(seconds: 42));
      expect(backend.loaded!.clipEnd, const Duration(seconds: 75));
      expect(backend.calls, ['load', 'play']);

      // A line of the transcript is on the master timeline: 60 s is 18 s into the slice.
      backend.calls.clear();
      await tester.tap(inPane(find.text('Flights are cheaper on Tuesday.')));
      await settle(tester);
      expect(backend.calls, ['seek:18000', 'play']);
    });

    evp('the waveform is the recording\'s own: the burst is where the audio is loud', (
      tester,
    ) async {
      await pumpBrainDump(tester);
      final painter = tester
          .widgetList<CustomPaint>(inPane(find.byType(CustomPaint)))
          .map((p) => p.painter)
          .whereType<EvpPainter>()
          .single;
      final peaks = painter.peaks;
      expect(peaks, hasLength(400));
      final loudest = peaks.indexOf(peaks.reduce(math.max));
      expect(loudest / peaks.length, closeTo(0.5, 0.02));
    });
  });

  group('the voice card on the stream', () {
    evp('tapping its waveform plays from there without opening the card', (tester) async {
      final backend = await pumpBrainDump(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
      container.read(selectedCardIdProvider.notifier).select(null);
      await settle(tester);
      final waveform = find.descendant(
        of: find.widgetWithText(IndexCard, 'Money worries'),
        matching: find.byType(EvpWaveformView),
      );
      final rect = tester.getRect(waveform);
      await tester.tapAt(rect.topLeft + Offset(rect.width / 2, 14));
      await settle(tester);
      // The slice is 75 s to 180 s: the middle of the waveform is about 52 s in.
      final seek = backend.calls.firstWhere((c) => c.startsWith('seek:'));
      final ms = int.parse(seek.substring(5));
      expect(ms / 1000, closeTo(105 / 2, 4));
      expect(container.read(selectedCardIdProvider), isNull, reason: 'the card did not open');
    });
  });
}
