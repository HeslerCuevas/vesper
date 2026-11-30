import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/digest_applier.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/inspection/connection_slots.dart';
import 'package:vesper/features/inspection/inspection_actions.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/inspection/inspection_widgets.dart';
import 'package:vesper/features/inspection/original_saver.dart';
import 'package:vesper/features/inspection/safe_markdown.dart';
import 'package:vesper/features/inspection/url_opener.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper/theme/vesper_metrics.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/test_images.dart';

/// Spec 03 tasks 2.1 to 2.5: the inspection view. Original on one side, what Vesper made of
/// it on the other, the same content as a pane, a sheet or a route.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

void inspect(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

class FakeSaver implements OriginalSaver {
  final saved = <({String fileName, Uint8List bytes, String mime})>[];

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mime,
  }) async {
    saved.add((fileName: fileName, bytes: bytes, mime: mime));
    return true;
  }
}

class FakeOpener implements UrlOpener {
  final opened = <String>[];
  UrlOpenResult result = UrlOpenResult.opened;

  @override
  Future<UrlOpenResult> open(String url) async {
    opened.add(url);
    return result;
  }
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<VesperDatabase> pumpInspection(
  WidgetTester tester, {
  required Future<List<MemoryCard>> Function(MediaStore media) cards,
  TestScreen screen = TestScreen.desktop,
  SettingsState settings = const SettingsState(),
  List<Override> overrides = const [],
}) async {
  final db = memoryDatabase();
  await tester.runAsync(() async {
    final media = MediaStore(db);
    await storeAll(CardRepository(db, media), await cards(media));
  });
  await pumpVesper(tester, screen: screen, database: db, settings: settings, overrides: overrides);
  await settle(tester);
  containerOf(tester).read(streamTabProvider.notifier).select(StreamTab.all);
  await settle(tester);
  return db;
}

Future<List<MemoryCard>> Function(MediaStore) plain(List<MemoryCard> cards) =>
    (_) async => cards;

MemoryCard note(String id, DateTime at, {String? headline, String? text, DateTime? touched}) =>
    makeCard(
      id,
      createdAt: at,
      headline: headline ?? 'Memory $id',
      text: text ?? 'Text of memory $id.',
      lastInteractedAt: touched,
    );

Finder inPane(Finder finder) => find.descendant(of: find.byType(InspectionView), matching: finder);

void main() {
  group('neighborCardId', () {
    const ids = ['a', 'b', 'c'];
    test('steps to the previous and next card and stops at the ends', () {
      expect(neighborCardId(ids, 'b', 1), 'c');
      expect(neighborCardId(ids, 'b', -1), 'a');
      expect(neighborCardId(ids, 'c', 1), isNull);
      expect(neighborCardId(ids, 'a', -1), isNull);
    });

    test('with nothing open, forward opens the first card and back opens nothing', () {
      expect(neighborCardId(ids, null, 1), 'a');
      expect(neighborCardId(ids, null, -1), isNull);
      expect(neighborCardId(ids, 'gone', 1), 'a');
      expect(neighborCardId(const [], 'a', 1), isNull);
    });
  });

  group('safe Markdown', () {
    test('reads headings, lists, emphasis and links', () {
      final blocks = parseSafeMarkdown(
        '# Title\n\nFirst **bold** and *soft* words\nwrapped onto a second line.\n\n'
        '- one\n- two\n1. first\n\nSee [the post](https://example.com/post).',
      );
      expect(blocks[0], isA<MdHeading>());
      expect(blocks[1], isA<MdParagraph>());
      expect(
        blocks[1].spans.map((s) => s.text).join(),
        'First bold and soft words wrapped onto a second line.',
      );
      expect(blocks[1].spans.where((s) => s.bold).single.text, 'bold');
      expect(blocks[1].spans.where((s) => s.italic).single.text, 'soft');
      expect(blocks.whereType<MdListItem>().map((b) => b.marker), ['-', '-', '1.']);
      expect(
        blocks.last.spans.where((s) => s.link != null).single.link,
        'https://example.com/post',
      );
    });

    test('only http and https links survive, and nothing is ever fetched', () {
      final blocks = parseSafeMarkdown(
        '[bad](javascript:alert(1)) [data](data:text/html,x) [file](file:///etc/passwd) '
        '![tracker](https://evil.example/pixel.png) <script>alert(1)</script> '
        '[good](http://example.com)',
      );
      final spans = blocks.single.spans;
      expect(spans.where((s) => s.link != null).map((s) => s.link), ['http://example.com']);
      final text = spans.map((s) => s.text).join();
      expect(text, contains('bad'));
      expect(text, contains('tracker'));
      expect(text, isNot(contains('pixel.png')));
      // Raw HTML is plain text, never markup.
      expect(text, contains('<script>alert(1)</script>'));
    });

    test('isSafeWebUrl accepts web addresses only', () {
      expect(isSafeWebUrl('https://example.com/a?b=c'), isTrue);
      expect(isSafeWebUrl('http://example.com'), isTrue);
      expect(isSafeWebUrl('javascript:alert(1)'), isFalse);
      expect(isSafeWebUrl('ftp://example.com'), isFalse);
      expect(isSafeWebUrl('https://'), isFalse);
      expect(isSafeWebUrl('example.com'), isFalse);
    });

    test(
      'the system opener refuses what is not a web address and copies where it cannot open',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        const opener = SystemUrlOpener();
        expect(await opener.open('javascript:alert(1)'), UrlOpenResult.refused);
        expect(await opener.open('https://example.com'), UrlOpenResult.copied);
      },
    );
  });

  group('original names', () {
    test('a stored name wins, else a plain one from the kind and type', () {
      expect(
        originalFileName(
          const RawInput(id: 'a', kind: Modality.image, order: 0, fileName: 'boarding-pass.png'),
        ),
        'boarding-pass.png',
      );
      expect(
        originalFileName(
          const RawInput(id: 'a', kind: Modality.audio, order: 0, mime: 'audio/webm'),
        ),
        'Voice note.webm',
      );
    });
  });

  group('pane on desktop', () {
    inspect('is 420 dp wide at 1280 and 480 dp wide at 1440', (tester) async {
      await pumpInspection(
        tester,
        screen: TestScreen.laptop,
        cards: plain([note('a', DateTime(2025, 11, 19, 20))]),
      );
      expect(tester.getSize(find.byType(InspectionView)).width, VesperMetrics.drawerWidthExpanded);
      expect(VesperMetrics.drawerWidthExpanded, 420);

      tester.view.physicalSize = TestScreen.desktop.size;
      await settle(tester);
      expect(tester.getSize(find.byType(InspectionView)).width, VesperMetrics.drawerWidthLarge);
      expect(VesperMetrics.drawerWidthLarge, 480);
    });

    inspect('slides a memory in over 220 to 280 ms, and not at all under reduced motion', (
      tester,
    ) async {
      await pumpInspection(tester, cards: plain([note('a', DateTime(2025, 11, 19, 20))]));
      final ms = VesperMetrics.standard.inMilliseconds;
      expect(ms, inInclusiveRange(220, 280));
      final switcher = tester.widget<AnimatedSwitcher>(
        find
            .descendant(of: find.byType(InspectionView), matching: find.byType(AnimatedSwitcher))
            .first,
      );
      expect(switcher.duration, VesperMetrics.standard);
    });

    inspect('under reduced motion the switch is instant', (tester) async {
      await pumpInspection(
        tester,
        settings: const SettingsState(reducedMotion: true),
        cards: plain([note('a', DateTime(2025, 11, 19, 20))]),
      );
      final switcher = tester.widget<AnimatedSwitcher>(
        find
            .descendant(of: find.byType(InspectionView), matching: find.byType(AnimatedSwitcher))
            .first,
      );
      expect(switcher.duration, Duration.zero);
    });

    inspect('opening a memory plays the whisper only when audio is on', (tester) async {
      var whispers = 0;
      Future<void> run({required bool audio}) async {
        whispers = 0;
        await pumpInspection(
          tester,
          settings: SettingsState(audioOn: audio),
          overrides: [whisperSoundProvider.overrideWithValue(() => whispers++)],
          cards: plain([
            note('a', DateTime(2025, 11, 19, 20), headline: 'Alpha'),
            note('b', DateTime(2025, 11, 19, 19), headline: 'Beta'),
          ]),
        );
        await tester.tap(find.widgetWithText(IndexCard, 'Beta'));
        await settle(tester);
      }

      await run(audio: true);
      expect(whispers, 1);
      // Stepping with the keyboard is not a new opening: no second whisper.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(whispers, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));

      await run(audio: false);
      expect(whispers, 0);
    });

    inspect('Left and Right move to the previous and next memory and touch it', (tester) async {
      final old = DateTime(2025, 10, 1, 9);
      final db = await pumpInspection(
        tester,
        cards: plain([
          note('a', DateTime(2025, 11, 19, 20), headline: 'Alpha'),
          note('b', DateTime(2025, 11, 19, 19), headline: 'Beta', touched: old),
          note('c', DateTime(2025, 11, 19, 18), headline: 'Gamma'),
        ]),
      );
      expect(inPane(find.text('Alpha')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(inPane(find.text('Alpha')), findsOneWidget, reason: 'nothing before the first');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(inPane(find.text('Beta')), findsOneWidget);
      expect(inPane(find.text('Alpha')), findsNothing);
      final beta = await tester.runAsync(() => CardRepository(db, MediaStore(db)).get('b'));
      expect(beta!.lastInteractedAt.isAfter(old), isTrue, reason: 'lastInteractedAt updated');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(inPane(find.text('Gamma')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(inPane(find.text('Gamma')), findsOneWidget, reason: 'nothing after the last');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(inPane(find.text('Beta')), findsOneWidget);
    });

    inspect('arrow keys do not step while typing in a field', (tester) async {
      await pumpInspection(
        tester,
        cards: plain([
          note('a', DateTime(2025, 11, 19, 20), headline: 'Alpha'),
          note('b', DateTime(2025, 11, 19, 19), headline: 'Beta'),
        ]),
      );
      await tester.tap(find.text('Edit'));
      await settle(tester);
      await tester.tap(inPane(find.byType(TextField)).first);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(inPane(find.byType(TextField)), findsWidgets);
      expect(
        find.descendant(of: find.byType(InspectionView), matching: find.text('Save')),
        findsOneWidget,
      );
    });

    inspect('Esc closes the pane', (tester) async {
      await pumpInspection(tester, cards: plain([note('a', DateTime(2025, 11, 19, 20))]));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Choose a memory to read it here.'), findsOneWidget);
    });
  });

  group('as you kept it', () {
    inspect('shows the whole raw text, never cut short', (tester) async {
      final paragraphs = [for (var i = 0; i < 12; i++) 'Paragraph $i. ${'word ' * 40}end$i.'];
      await pumpInspection(
        tester,
        cards: plain([
          note('long', DateTime(2025, 11, 19, 20), headline: 'Long', text: paragraphs.join('\n\n')),
        ]),
      );
      // The raw text is one block; it is in the tree in full, not clamped.
      final text = tester.widget<Text>(inPane(find.textContaining('Paragraph 0.')));
      expect(text.data, paragraphs.join('\n\n'));
      expect(text.maxLines, isNull);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
    });

    inspect('shows a picture in a zoomable viewer and downloads the exact original bytes', (
      tester,
    ) async {
      final saver = FakeSaver();
      late Uint8List png;
      await pumpInspection(
        tester,
        overrides: [originalSaverProvider.overrideWithValue(saver)],
        cards: (media) async {
          png = await bandedPng();
          final stored = await media.put(png, mime: 'image/png');
          return [
            makeCard(
              'pic',
              createdAt: DateTime(2025, 11, 19, 20),
              headline: 'Boarding pass',
            ).copyWith(
              rawInputs: [
                RawInput(
                  id: 'pic_img',
                  kind: Modality.image,
                  order: 0,
                  mediaId: stored.id,
                  mime: 'image/png',
                  fileName: 'boarding-pass.png',
                ),
              ],
              modalities: const [Modality.image],
            ),
          ];
        },
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(inPane(find.byType(ZoomableImage)), findsOneWidget);
      final viewer = tester.widget<InteractiveViewer>(inPane(find.byType(InteractiveViewer)));
      expect(viewer.maxScale, greaterThan(1));
      expect(viewer.minScale, 1);

      await tester.tap(inPane(find.text('Download original')));
      await settle(tester);
      expect(saver.saved, hasLength(1));
      expect(saver.saved.single.fileName, 'boarding-pass.png');
      expect(saver.saved.single.mime, 'image/png');
      expect(saver.saved.single.bytes, png);
      expect(inPane(find.text('Saved.')), findsOneWidget);
    });

    inspect('a missing original says so and keeps the page working', (tester) async {
      await pumpInspection(
        tester,
        cards: (media) async {
          final stored = await media.put(Uint8List.fromList([1, 2, 3]), mime: 'image/png');
          return [
            makeCard('pic', createdAt: DateTime(2025, 11, 19, 20), headline: 'Broken').copyWith(
              rawInputs: [
                RawInput(
                  id: 'pic_img',
                  kind: Modality.image,
                  order: 0,
                  mediaId: stored.id,
                  mime: 'image/png',
                ),
              ],
              modalities: const [Modality.image],
            ),
          ];
        },
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(inPane(find.text('Original unavailable')), findsOneWidget);
      expect(inPane(find.text('Download original')), findsOneWidget);
    });

    inspect('a saved link shows its archive, a safe snapshot and Open original', (tester) async {
      final opener = FakeOpener();
      await pumpInspection(
        tester,
        overrides: [urlOpenerProvider.overrideWithValue(opener)],
        cards: plain([
          makeCard(
            'link',
            createdAt: DateTime(2025, 11, 19, 20),
            headline: 'Boring mornings',
          ).copyWith(
            rawInputs: const [
              RawInput(
                id: 'link_url',
                kind: Modality.url,
                order: 0,
                sourceUrl: 'https://www.example.com/boring-mornings',
              ),
            ],
            modalities: const [Modality.url],
            linkArchives: const [
              LinkArchive(
                url: 'https://www.example.com/boring-mornings',
                title: 'Why quiet mornings work',
                bullets: ['Do less before breakfast.', 'Keep the phone out of reach.'],
                snapshotText:
                    '# The case\n\nRead the [full essay](https://example.com/essay) or '
                    '[this](javascript:alert(1)).\n\n- one page by hand',
              ),
            ],
          ),
        ]),
      );
      expect(inPane(find.text('example.com')), findsOneWidget);
      expect(inPane(find.text('Why quiet mornings work')), findsOneWidget);
      expect(inPane(find.text('Do less before breakfast.')), findsOneWidget);
      expect(inPane(find.text('The case')), findsOneWidget);
      expect(inPane(find.text('one page by hand')), findsOneWidget);

      await tester.tap(inPane(find.text('Open original')));
      await settle(tester);
      expect(opener.opened, ['https://www.example.com/boring-mornings']);

      // A link inside the snapshot opens through the same safe opener.
      final markdown = tester.widget<SafeMarkdown>(inPane(find.byType(SafeMarkdown)));
      markdown.onOpenLink('https://example.com/essay');
      expect(opener.opened.last, 'https://example.com/essay');
    });

    inspect('where the browser cannot open, Open original copies the address and says so', (
      tester,
    ) async {
      final opener = FakeOpener()..result = UrlOpenResult.copied;
      await pumpInspection(
        tester,
        overrides: [urlOpenerProvider.overrideWithValue(opener)],
        cards: plain([
          makeCard('link', createdAt: DateTime(2025, 11, 19, 20), headline: 'A link').copyWith(
            rawInputs: const [
              RawInput(
                id: 'link_url',
                kind: Modality.url,
                order: 0,
                sourceUrl: 'https://example.com/a',
              ),
            ],
            modalities: const [Modality.url],
          ),
        ]),
      );
      await tester.tap(inPane(find.text('Open original')));
      await settle(tester);
      expect(inPane(find.textContaining('The link is copied')), findsOneWidget);
    });
  });

  group('as Vesper read it', () {
    inspect('shows the summary, the description, the palette, the OCR text and the table', (
      tester,
    ) async {
      await pumpInspection(
        tester,
        cards: plain([
          makeCard(
            'pic',
            createdAt: DateTime(2025, 11, 19, 20),
            headline: 'Receipt',
            text: 'Bought frames.',
            summary: 'A receipt for two picture frames.',
          ).copyWith(
            visualDescription: 'A paper receipt on a wooden table.',
            visualMetadata: const VisualMetadata(
              dominantColors: ['warm white', 'deep navy'],
              hexPalette: ['#F4F1EA', '#1B2A41', 'not a color'],
            ),
            ocrText: 'FRAMING CO. Total 48.00',
            structuredTable: const StructuredTable(
              headers: ['Item', 'Price'],
              rows: [
                ['Frame', '30'],
                ['Mat', '18'],
              ],
            ),
            topicTags: const ['receipt', 'frames'],
          ),
        ]),
      );
      expect(inPane(find.text('A receipt for two picture frames.')), findsOneWidget);
      expect(inPane(find.text('A paper receipt on a wooden table.')), findsOneWidget);
      expect(inPane(find.byKey(const ValueKey('swatch_#F4F1EA'))), findsOneWidget);
      expect(inPane(find.byKey(const ValueKey('swatch_#1B2A41'))), findsOneWidget);
      expect(inPane(find.text('warm white, deep navy')), findsOneWidget);
      expect(inPane(find.text('FRAMING CO. Total 48.00')), findsOneWidget);
      expect(inPane(find.text('Frame')), findsOneWidget);
      expect(inPane(find.text('receipt')), findsOneWidget);
    });

    inspect('has empty slots for connections, contradictions and people (spec 04)', (tester) async {
      await pumpInspection(tester, cards: plain([note('a', DateTime(2025, 11, 19, 20))]));
      expect(inPane(find.byType(ConnectedMemoriesSlot)), findsOneWidget);
      expect(inPane(find.byType(ContradictionsSlot)), findsOneWidget);
      expect(inPane(find.byType(DossiersSlot)), findsOneWidget);
      expect(inPane(find.text('Connected memories')), findsOneWidget);
      expect(inPane(find.text('Contradiction alerts')), findsOneWidget);
      expect(inPane(find.text('People')), findsOneWidget);
    });

    inspect('a card still being divined says so instead of an empty section', (tester) async {
      await pumpInspection(
        tester,
        cards: plain([
          note(
            'a',
            DateTime(2025, 11, 19, 20),
          ).copyWith(digestion: const Digestion(status: DigestionStatus.divining), headline: null),
        ]),
      );
      expect(inPane(find.text('Vesper is still reading this.')), findsOneWidget);
    });

    inspect('editing tags saves them, marks them user edited and re-digestion keeps them', (
      tester,
    ) async {
      final db = await pumpInspection(
        tester,
        cards: plain([
          note(
            'a',
            DateTime(2025, 11, 19, 20),
            headline: 'Alpha',
          ).copyWith(topicTags: const ['one', 'two']),
        ]),
      );
      await tester.tap(find.text('Edit'));
      await settle(tester);
      await tester.tap(inPane(find.byIcon(VesperIcons.close)).first);
      await settle(tester);
      await tester.enterText(inPane(find.byType(TextField)).last, '  three  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      await tester.tap(inPane(find.text('Save')));
      await settle(tester);

      final repo = CardRepository(db, MediaStore(db));
      final saved = await tester.runAsync(() => repo.get('a'));
      expect(saved!.topicTags, ['two', 'three']);
      expect(saved.userEdited?.tags, isTrue);
      expect(saved.userEdited?.headline, isFalse, reason: 'the title was not touched');
      expect(saved.rawInputs.single.text, 'Text of memory a.', reason: 'the original is untouched');

      // Tear the screen down first: a database transaction should not run beside its live
      // widget streams in a test.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => DigestApplier(db: db, cards: repo).apply(
          const DigestResult(
            jobId: 'j',
            cardId: 'a',
            status: JobStatus.done,
            headline: 'Crew headline',
            topicTags: ['crew'],
          ),
          requestedSteps: const [DigestStep.archivist],
        ),
      );
      final after = await tester.runAsync(() => repo.get('a'));
      expect(after!.topicTags, ['two', 'three'], reason: 're-digestion keeps the edited tags');
      expect(after.headline, 'Crew headline', reason: 'the title was not edited, so it follows');
    });

    inspect('tapping the title edits it, and Cancel changes nothing', (tester) async {
      final db = await pumpInspection(
        tester,
        cards: plain([note('a', DateTime(2025, 11, 19, 20), headline: 'Alpha')]),
      );
      await tester.tap(inPane(find.text('Alpha')));
      await settle(tester);
      await tester.enterText(inPane(find.byType(TextField)).first, 'Changed my mind');
      await tester.tap(inPane(find.text('Cancel')));
      await settle(tester);
      final saved = await tester.runAsync(() => CardRepository(db, MediaStore(db)).get('a'));
      expect(saved!.headline, 'Alpha');
      expect(saved.userEdited, isNull);
    });
  });

  group('tablet sheet and phone route', () {
    inspect('tablets open a draggable sheet that Left and Right and Esc work on', (tester) async {
      await pumpInspection(
        tester,
        cards: plain([
          note('a', DateTime(2025, 11, 19, 20), headline: 'Alpha'),
          note('b', DateTime(2025, 11, 19, 19), headline: 'Beta'),
        ]),
      );
      tester.view.physicalSize = const Size(800, 1000);
      await settle(tester);
      await tester.tap(find.widgetWithText(IndexCard, 'Alpha'));
      await settle(tester);
      expect(find.byType(DraggableScrollableSheet), findsOneWidget);
      expect(find.text('Keep this close to the surface'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(
        find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.text('Beta')),
        findsOneWidget,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.byType(DraggableScrollableSheet), findsNothing);
    });

    inspect('phones open a route, Right moves to the next memory and Esc goes back', (
      tester,
    ) async {
      await pumpInspection(
        tester,
        screen: TestScreen.phone,
        cards: plain([
          note('a', DateTime(2025, 11, 19, 20), headline: 'Alpha'),
          note('b', DateTime(2025, 11, 19, 19), headline: 'Beta'),
        ]),
      );
      await tester.tap(find.widgetWithText(IndexCard, 'Alpha'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Keep this close to the surface'), findsOneWidget);
      expect(find.text('Alpha'), findsWidgets);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Beta'), findsWidgets);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Keep this close to the surface'), findsNothing);
    });
  });
}
