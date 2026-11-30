import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/outbox_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/playback/audio_backend.dart';
import 'package:vesper/features/playback/playback_controller.dart';
import 'package:vesper/features/stream/card_bodies.dart';
import 'package:vesper/features/stream/card_text.dart';
import 'package:vesper/features/stream/card_view_model.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/retry_mark.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/theme/quiet_button.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/test_images.dart';

/// Spec 03 tasks 1.1 to 1.4: every card has the same calm anatomy, whatever it is made
/// of. A serif title, a short preview (or a table, a picture, a link header), a waveform
/// for voice, and a quiet timestamp. Nothing else on a resting card.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);
final _at = DateTime(2025, 11, 19, 20, 12);

void anatomy(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

class SilentBackend implements AudioBackend {
  final calls = <String>[];

  @override
  Future<void> load(Uint8List bytes, {required String mime}) async => calls.add('load');

  @override
  Future<void> seek(Duration position) async => calls.add('seek:${position.inMilliseconds}');

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Stream<Duration> get positions => const Stream.empty();

  @override
  Stream<void> get completed => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

Future<VesperDatabase> pumpCards(
  WidgetTester tester,
  List<MemoryCard> cards, {
  TestScreen screen = TestScreen.desktop,
  Future<void> Function(MediaStore media)? seed,
  SilentBackend? backend,
}) async {
  final db = memoryDatabase();
  await tester.runAsync(() async {
    if (seed != null) await seed(MediaStore(db));
    await storeAll(CardRepository(db, MediaStore(db)), cards);
  });
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    overrides: [if (backend != null) audioBackendProvider.overrideWithValue(backend)],
  );
  await settle(tester);
  ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
      .read(streamTabProvider.notifier)
      .select(StreamTab.all);
  await settle(tester);
  return db;
}

/// A window tall enough that the lazy stream builds every card.
Future<void> makeTall(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 3600);
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Finder card(String title) => find.widgetWithText(IndexCard, title);

MemoryCard textCard() => makeCard(
  'text',
  createdAt: _at,
  headline: 'The room after rain',
  text:
      'The whole apartment felt rinsed clean. I opened the window and listened to the gutters '
      'for a while, then wrote down what the street smelled like before it dried again.',
);

MemoryCard tableCard() =>
    makeCard(
      'table',
      createdAt: _at.subtract(const Duration(minutes: 5)),
      headline: 'Laptops compared',
      text: 'Three laptops, spoken out loud.',
      summary: 'A summary that a table card does not repeat.',
    ).copyWith(
      structuredTable: const StructuredTable(
        headers: ['Laptop', 'Price', 'Battery', 'Weight'],
        rows: [
          ['Aero', '1200', '9 hours', '1.3 kg'],
          ['Slate', '900', '14 hours', '1.1 kg'],
          ['Bolt', '1500', '11 hours', '1.6 kg'],
          ['Fourth', '777', '7 hours', '2.0 kg'],
          ['Fifth', '555', '5 hours', '2.5 kg'],
        ],
      ),
    );

MemoryCard imageCard(
  String mediaId, {
  String id = 'image',
  String headline = 'Boarding pass',
  Duration age = const Duration(minutes: 10),
}) => makeCard(id, createdAt: _at.subtract(age), headline: headline, text: 'Gate 14, seat 22A.')
    .copyWith(
      rawInputs: [
        RawInput(id: '${id}_raw', kind: Modality.text, order: 0, text: 'Gate 14, seat 22A.'),
        RawInput(
          id: '${id}_img',
          kind: Modality.image,
          order: 1,
          mediaId: mediaId,
          mime: 'image/png',
        ),
      ],
      modalities: const [Modality.text, Modality.image],
    );
MemoryCard linkCard({String? archiveTitle = 'Why quiet mornings work'}) =>
    makeCard(
      'link',
      createdAt: _at.subtract(const Duration(minutes: 15)),
      headline: 'The case for boring mornings',
      summary: 'An essay on doing less before breakfast.',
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
      linkArchives: [
        LinkArchive(
          url: 'https://www.example.com/boring-mornings',
          title: archiveTitle,
          bullets: const [],
        ),
      ],
    );

MemoryCard voiceCard(String mediaId, {bool playable = true}) =>
    makeCard(
      'voice',
      createdAt: _at.subtract(const Duration(minutes: 20)),
      headline: 'Walk home',
      summary: 'A short recording from the walk home.',
      voice: true,
    ).copyWith(
      rawInputs: [
        RawInput(
          id: 'voice_r0',
          kind: Modality.audio,
          order: 0,
          mediaId: playable ? mediaId : null,
          mime: 'audio/webm',
          durationSec: 72,
        ),
      ],
    );

void main() {
  group('card view model', () {
    test('a text card has a title and a preview and none of the other bodies', () {
      final vm = CardViewModel.of(textCard());
      expect(vm.title, 'The room after rain');
      expect(vm.excerpt, startsWith('The whole apartment'));
      expect([vm.table, vm.imageMediaId, vm.link, vm.voice], everyElement(isNull));
      expect(vm.divining, isFalse);
      expect(vm.canRetry, isFalse);
    });

    test('a table preview keeps three rows and three columns, and counts what it hides', () {
      final vm = CardViewModel.of(tableCard());
      final table = vm.table!;
      expect(table.headers, ['Laptop', 'Price', 'Battery']);
      expect(table.rows, hasLength(3));
      expect(table.rows.every((r) => r.length == 3), isTrue);
      expect(table.hiddenRows, 2);
    });

    test('a link reads from its archive, else from its raw address', () {
      expect(firstLink(linkCard())!.domain, 'example.com');
      expect(firstLink(linkCard())!.title, 'Why quiet mornings work');
      final raw = linkCard().copyWith(linkArchives: null, headline: null, summary: null);
      expect(firstLink(raw)!.title, isNull);
      expect(cardTitle(raw), 'example.com', reason: 'a link with no headline names its domain');
      expect(domainOf('not a url'), isNull);
    });

    test('a voice card says what it plays, a Brain Dump child only its slice', () {
      final child = voiceCard('m').copyWith(audioSlice: const AudioSlice(startSec: 10, endSec: 25));
      expect(CardViewModel.of(voiceCard('m')).voice!.lengthSec, 72);
      expect(CardViewModel.of(child).voice!.lengthSec, 15);
      expect(CardViewModel.of(voiceCard('m', playable: false)).voice!.playable, isFalse);
    });

    test('equal cards give equal view models, so a card does not rebuild for nothing', () {
      expect(CardViewModel.of(tableCard()), CardViewModel.of(tableCard()));
      expect(
        CardViewModel.of(tableCard()),
        isNot(CardViewModel.of(tableCard().copyWith(headline: 'Changed'))),
      );
    });

    test('a card watches only its own view model', () async {
      final db = memoryDatabase();
      addTearDown(db.close);
      final repo = CardRepository(db, MediaStore(db));
      final a = makeCard('a', createdAt: _at, headline: 'Alpha', text: 'First card');
      final b = makeCard('b', createdAt: _at, headline: 'Beta', text: 'Second card');
      await storeAll(repo, [a, b]);
      final container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
      addTearDown(container.dispose);

      var builds = 0;
      final sub = container.listen(cardViewModelProvider('a'), (_, _) => builds++);
      addTearDown(sub.close);
      Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 120));
      await container.read(allCardsProvider.future);
      await flush();
      expect(container.read(cardViewModelProvider('a'))!.title, 'Alpha');
      final before = builds;

      await repo.upsert(b.copyWith(headline: 'Beta, edited'));
      await flush();
      expect(container.read(cardViewModelProvider('b'))!.title, 'Beta, edited');
      expect(builds, before, reason: 'card a was not told that card b changed');

      await repo.upsert(a.copyWith(headline: 'Alpha, edited'));
      await flush();
      expect(builds, before + 1);
    });
  });

  group('bodies', () {
    anatomy('a text card: title, two-line preview and the quiet timestamp, nothing else', (
      tester,
    ) async {
      await pumpCards(tester, [textCard()]);
      final c = card('The room after rain');
      expect(find.descendant(of: c, matching: find.text('Today, 8:12 PM')), findsOneWidget);
      final preview = tester.widget<Text>(
        find.descendant(of: c, matching: find.textContaining('The whole apartment')),
      );
      expect(preview.maxLines, 2);
      expect(preview.overflow, TextOverflow.ellipsis);
      for (final absent in [
        MiniEvp,
        CardTablePreview,
        CardImageThumbnail,
        CardLinkHeader,
        RetryMark,
      ]) {
        expect(
          find.descendant(of: c, matching: find.byWidgetPredicate((w) => w.runtimeType == absent)),
          findsNothing,
          reason: '$absent',
        );
      }
    });

    anatomy('a table card previews three rows and shows no text preview', (tester) async {
      await pumpCards(tester, [tableCard()]);
      final c = card('Laptops compared');
      expect(find.descendant(of: c, matching: find.byType(CardTablePreview)), findsOneWidget);
      for (final shown in ['Laptop', 'Price', 'Battery', 'Aero', 'Slate', 'Bolt', '9 hours']) {
        expect(
          find.descendant(of: c, matching: find.text(shown)),
          findsOneWidget,
          reason: shown,
        );
      }
      for (final hidden in ['Weight', 'Fourth', 'Fifth', '1.3 kg']) {
        expect(
          find.descendant(of: c, matching: find.text(hidden)),
          findsNothing,
          reason: hidden,
        );
      }
      expect(find.descendant(of: c, matching: find.textContaining('A summary that')), findsNothing);
      expect(find.descendant(of: c, matching: find.byIcon(VesperIcons.table)), findsOneWidget);
    });

    anatomy('an image thumbnail shows the picture, then falls back when the original is gone', (
      tester,
    ) async {
      String? good;
      String? bad;
      final db = memoryDatabase();
      final media = MediaStore(db);
      await tester.runAsync(() async {
        good = (await media.put(await bandedPng(), mime: 'image/png')).id;
        bad = (await media.put(Uint8List.fromList([1, 2, 3, 4]), mime: 'image/png')).id;
        final repo = CardRepository(db, media);
        await repo.upsert(imageCard(good!));
        await repo.upsert(
          imageCard(bad!, id: 'broken', headline: 'Broken picture', age: const Duration(hours: 1)),
        );
      });
      await pumpVesper(tester, database: db);
      await settle(tester);
      ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
          .read(streamTabProvider.notifier)
          .select(StreamTab.all);
      await settle(tester);
      await makeTall(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));

      final thumbnail = find.descendant(
        of: card('Boarding pass'),
        matching: find.byType(CardImageThumbnail),
      );
      expect(thumbnail, findsOneWidget);
      expect(
        tester
            .widget<AspectRatio>(find.descendant(of: thumbnail, matching: find.byType(AspectRatio)))
            .aspectRatio,
        closeTo(4 / 3, 1e-9),
      );
      expect(find.descendant(of: thumbnail, matching: find.byType(Image)), findsOneWidget);

      expect(
        find.descendant(of: card('Broken picture'), matching: find.text('Original unavailable')),
        findsOneWidget,
      );
      // The raw text of the card stays readable beside it.
      expect(
        find.descendant(of: card('Boarding pass'), matching: find.text('Gate 14, seat 22A.')),
        findsOneWidget,
      );

      // Phones use 16:10.
      tester.view.physicalSize = TestScreen.phone.size;
      await settle(tester);
      expect(
        tester
            .widget<AspectRatio>(
              find.descendant(
                of: find.descendant(
                  of: card('Boarding pass'),
                  matching: find.byType(CardImageThumbnail),
                ),
                matching: find.byType(AspectRatio),
              ),
            )
            .aspectRatio,
        closeTo(16 / 10, 1e-9),
      );
    });

    anatomy('a link card shows the favicon stand-in, the domain and the archived title', (
      tester,
    ) async {
      await pumpCards(tester, [linkCard()]);
      final c = card('The case for boring mornings');
      expect(find.descendant(of: c, matching: find.byType(CardLinkHeader)), findsOneWidget);
      expect(find.descendant(of: c, matching: find.text('example.com')), findsOneWidget);
      expect(
        find.descendant(of: c, matching: find.text('Why quiet mornings work')),
        findsOneWidget,
      );
      expect(find.descendant(of: c, matching: find.byIcon(VesperIcons.link)), findsOneWidget);
    });

    anatomy('a link whose archived title is already the headline does not say it twice', (
      tester,
    ) async {
      await pumpCards(tester, [linkCard(archiveTitle: 'The case for boring mornings')]);
      expect(find.text('The case for boring mornings'), findsWidgets);
      final c = card('The case for boring mornings');
      expect(
        find.descendant(of: c, matching: find.text('The case for boring mornings')),
        findsOneWidget,
      );
    });

    anatomy('a voice card has a play control and the waveform, and plays through one player', (
      tester,
    ) async {
      final backend = SilentBackend();
      String? media;
      final db = memoryDatabase();
      await tester.runAsync(() async {
        media = (await MediaStore(
          db,
        ).put(Uint8List.fromList(List.generate(40, (i) => i)), mime: 'audio/webm')).id;
        await storeAll(CardRepository(db, MediaStore(db)), [voiceCard(media!)]);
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

      final c = card('Walk home');
      expect(find.descendant(of: c, matching: find.byType(MiniEvp)), findsOneWidget);
      expect(find.descendant(of: c, matching: find.text('1:12')), findsOneWidget);
      final play = find.descendant(of: c, matching: find.bySemanticsLabel('Play voice note'));
      expect(play, findsOneWidget);

      await tester.tap(find.descendant(of: c, matching: find.byIcon(VesperIcons.play)));
      await settle(tester);
      expect(backend.calls, containsAllInOrder(['load', 'seek:0', 'play']));
      expect(
        find.descendant(of: c, matching: find.bySemanticsLabel('Stop voice note')),
        findsOneWidget,
      );
      // Tapping the control did not open the card.
      expect(
        ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
            .read(playbackControllerProvider)
            .cardId,
        'voice',
      );
    });

    anatomy('a voice note with no stored original draws the waveform without a play control', (
      tester,
    ) async {
      await pumpCards(tester, [voiceCard('none', playable: false)]);
      final c = card('Walk home');
      expect(find.descendant(of: c, matching: find.byType(MiniEvp)), findsOneWidget);
      expect(find.descendant(of: c, matching: find.byIcon(VesperIcons.play)), findsNothing);
    });
  });

  group('failed and partial digestion', () {
    MemoryCard withDigestion(Digestion digestion) => makeCard(
      'd',
      createdAt: _at,
      headline: 'Call Maya',
      text: 'Remember to call Maya tomorrow about the keys.',
    ).copyWith(digestion: digestion);

    anatomy('a failed card keeps its raw text readable and offers the retry icon', (tester) async {
      await pumpCards(tester, [
        withDigestion(const Digestion(status: DigestionStatus.failed)).copyWith(headline: null),
      ]);
      final c = find.byType(IndexCard);
      expect(
        find.descendant(
          of: c,
          matching: find.text('Remember to call Maya tomorrow about the keys.'),
        ),
        findsWidgets,
      );
      expect(find.descendant(of: c, matching: find.byType(RetryMark)), findsOneWidget);
      expect(find.descendant(of: c, matching: find.text('Divining...')), findsNothing);
    });

    anatomy('a failed digestion with no step list re-queues every step for its modalities', (
      tester,
    ) async {
      final db = memoryDatabase();
      await tester.runAsync(() async {
        final repo = CardRepository(db, MediaStore(db));
        final card = await repo.insertCapture(
          const CaptureDraft(text: 'Remember to call Maya tomorrow'),
          id: 'f1',
        );
        await repo.upsert(
          card.copyWith(
            headline: 'Call Maya',
            digestion: const Digestion(status: DigestionStatus.failed),
          ),
        );
      });
      await pumpVesper(tester, database: db);
      await settle(tester);
      expect(find.byType(RetryMark), findsOneWidget);
      await tester.tap(find.byType(RetryMark));
      await settle(tester);
      final job = await tester.runAsync(() => OutboxRepository(db).forCard('f1'));
      expect(job!.steps, CardRepository.stepsFor(const [Modality.text]));
      expect(find.text('Divining...'), findsOneWidget);
    });
    anatomy('a partly digested card shows the icon, a digesting one shows only the quiet line', (
      tester,
    ) async {
      await pumpCards(tester, [
        withDigestion(
          const Digestion(status: DigestionStatus.indexed, failedSteps: [DigestStep.oracle]),
        ),
        withDigestion(const Digestion(status: DigestionStatus.divining)).copyWith(
          id: 'e',
          rawInputs: const [
            RawInput(id: 'e_raw', kind: Modality.text, order: 0, text: 'Another thought'),
          ],
        ),
      ]);
      expect(find.byType(RetryMark), findsOneWidget);
      expect(find.text('Divining...'), findsOneWidget);
    });

    test('the retry sentences are plain', () {
      MemoryCard of(Digestion d) => makeCard('x', createdAt: _at).copyWith(digestion: d);
      expect(
        failedStepsSentence(of(const Digestion(status: DigestionStatus.failed))),
        'The digestion did not finish. It can run again.',
      );
      expect(failedStepsSentence(of(const Digestion(status: DigestionStatus.indexed))), isNull);
    });
  });

  group('resting cards stay calm', () {
    anatomy('no chips, buttons, caps or switches on any resting card', (tester) async {
      String? media;
      final db = memoryDatabase();
      await tester.runAsync(() async {
        final store = MediaStore(db);
        media = (await store.put(
          Uint8List.fromList(List.generate(40, (i) => i)),
          mime: 'audio/webm',
        )).id;
        final image = (await store.put(await bandedPng(), mime: 'image/png')).id;
        await storeAll(CardRepository(db, store), [
          textCard(),
          tableCard(),
          imageCard(image),
          linkCard(),
          voiceCard(media!),
        ]);
      });
      await pumpVesper(tester, database: db);
      await settle(tester);
      ProviderScope.containerOf(tester.element(find.byType(VesperShell)))
          .read(streamTabProvider.notifier)
          .select(StreamTab.all);
      await settle(tester);
      await makeTall(tester);
      expect(find.byType(IndexCard), findsNWidgets(5));

      final cards = find.byType(IndexCard);
      for (final banned in [
        Chip,
        ActionChip,
        FilterChip,
        InputChip,
        TextButton,
        OutlinedButton,
        ElevatedButton,
        FilledButton,
        Switch,
        QuietButton,
      ]) {
        expect(
          find.descendant(
            of: cards,
            matching: find.byWidgetPredicate((w) => w.runtimeType == banned),
          ),
          findsNothing,
          reason: '$banned on a resting card',
        );
      }
      for (final text in tester.widgetList<Text>(
        find.descendant(of: cards, matching: find.byType(Text)),
      )) {
        final data = text.data ?? '';
        if (data.length > 3 && RegExp('[A-Za-z]').hasMatch(data)) {
          expect(data, isNot(data.toUpperCase()), reason: 'all-caps text "$data"');
        }
      }
    });
  });
}
