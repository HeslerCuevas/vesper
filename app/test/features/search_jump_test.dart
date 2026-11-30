import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/playback/audio_player_service.dart';
import 'package:vesper/features/search/play_from_chip.dart';
import 'package:vesper/features/search/search_results.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/fake_audio_backend.dart';
import '../support/test_audio.dart';

/// Spec 04 task 3.2 (Requirement 5.2): a match in a transcript shows `01:42`, and the chip
/// opens the card and starts playback within one second of the matching segment.

final _now = DateTime(2025, 11, 19, 21, 30);
final _at = DateTime(2025, 11, 19, 20);

void jump(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

Future<FakeAudioBackend> _pump(WidgetTester tester) async {
  final backend = FakeAudioBackend();
  final db = memoryDatabase();
  await tester.runAsync(() async {
    final media = MediaStore(db);
    final stored = await media.put(burstWav(), mime: 'audio/wav', durationSec: 180);
    RawInput voice(String id) => RawInput(
      id: '${id}_r0',
      kind: Modality.audio,
      order: 0,
      mediaId: stored.id,
      mime: 'audio/wav',
      durationSec: 180,
    );
    final repo = CardRepository(db, media);
    await storeAll(repo, [
      // A whole recording: the match is 102 s in.
      makeCard('call', createdAt: _at, headline: 'Afternoon call', voice: true).copyWith(
        rawInputs: [voice('call')],
        transcriptSegments: const [
          TranscriptSegment(text: 'The light between the trees was lovely', startSec: 0, endSec: 6),
          TranscriptSegment(
            text: 'Then Carlos called about the invoice for the printer',
            startSec: 102.4,
            endSec: 110,
          ),
        ],
      ),
      makeCard(
        'master',
        createdAt: _at.subtract(const Duration(hours: 3)),
        headline: 'Walk and talk',
        voice: true,
      ).copyWith(rawInputs: [voice('master')]),
      // A Brain Dump child: it plays 75 s to 180 s of the master, and the transcript times
      // are on the master's timeline.
      makeCard(
        'slice',
        createdAt: _at.subtract(const Duration(hours: 2)),
        headline: 'Money worries',
        voice: true,
      ).copyWith(
        rawInputs: [voice('slice')],
        brainDumpParentId: 'master',
        audioSlice: const AudioSlice(startSec: 75, endSec: 180),
        transcriptSegments: const [
          TranscriptSegment(text: 'And the budget worries me', startSec: 75, endSec: 100),
          TranscriptSegment(text: 'The zeppelin deposit is due', startSec: 100, endSec: 120),
        ],
      ),
    ]);
  });
  await pumpVesper(
    tester,
    database: db,
    overrides: [audioBackendProvider.overrideWithValue(backend)],
  );
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 150));
  }
  return backend;
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(of: find.byType(SearchField), matching: find.byType(TextField)),
    text,
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
  }
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 150));
  }
}

int _seekMs(FakeAudioBackend backend) {
  final seek = backend.calls.lastWhere((c) => c.startsWith('seek:'));
  return int.parse(seek.substring('seek:'.length));
}

void main() {
  test('the chip label is minutes and seconds, both two digits', () {
    expect(playChipLabel(102.4), '01:42');
    expect(playChipLabel(0), '00:00');
    expect(playChipLabel(59.6), '01:00');
    expect(playChipLabel(3725), '62:05');
    expect(playChipLabel(-4), '00:00');
    expect(playChipLabel(double.nan), '00:00');
  });

  jump('a transcript hit shows the time of the matching segment', (tester) async {
    await _pump(tester);
    await _search(tester, 'printer');
    expect(find.byType(SearchResultCard), findsOneWidget);
    expect(find.text('01:42'), findsOneWidget);
    final chip = tester.widget<PlayFromChip>(find.byType(PlayFromChip));
    expect(chip.seconds, 102.4);
    expect(chip.cardId, 'call');
  });

  jump('the first matching segment wins, and a match in the first line is 00:00', (tester) async {
    await _pump(tester);
    await _search(tester, 'trees');
    expect(find.text('00:00'), findsOneWidget);
  });

  jump('tapping the chip opens the card and plays within 1 s of the segment', (tester) async {
    final backend = await _pump(tester);
    await _search(tester, 'printer');
    await tester.tap(find.bySemanticsLabel('Play from 01:42'));
    await _settle(tester);

    final container = ProviderScope.containerOf(tester.element(find.byType(SearchField)));
    expect(container.read(selectedCardIdProvider), 'call', reason: 'the card opens');
    expect(backend.calls, contains('play'));
    expect((_seekMs(backend) - 102400).abs(), lessThanOrEqualTo(1000));
    expect(container.read(audioPlayerProvider).cardId, 'call');
  });

  jump('a Brain Dump slice plays from its own part, still within 1 s', (tester) async {
    final backend = await _pump(tester);
    await _search(tester, 'zeppelin');
    expect(find.text('01:40'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Play from 01:40'));
    await _settle(tester);
    // The slice starts at 75 s of the master, so segment time 100 s is 25 s into the slice.
    expect((_seekMs(backend) - 25000).abs(), lessThanOrEqualTo(1000));
    expect(backend.calls, contains('play'));
    final loaded = backend.loaded!;
    expect(loaded.clipStart, const Duration(seconds: 75));
  });

  jump('a hit outside the transcript has no play chip', (tester) async {
    await _pump(tester);
    await _search(tester, 'walk');
    expect(find.byType(SearchResultCard), findsOneWidget);
    expect(find.byType(PlayFromChip), findsNothing);
  });
}
