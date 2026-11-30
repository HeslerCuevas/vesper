import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/breakpoints.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/fx/ambient_clock.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper/theme/vesper_theme.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';
import '../support/golden_support.dart';
import '../support/test_images.dart';

/// Spec 03 task 1.4: one golden per card modality and state, each drawn alone on the canvas
/// at the grid's card width. The scenes use the test font so they match across machines
/// (see `golden_support.dart`). Re-record on purpose with
/// `flutter test --update-goldens test/features/card_golden_test.dart`.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);
final _at = DateTime(2025, 11, 19, 20, 12);
final _stale = _now.subtract(const Duration(days: 20));

const _sceneWidth = 372.0;

/// Draws the card [build] returns. [build] runs first and may store media the card uses.
Future<void> _scene(
  WidgetTester tester,
  String golden, {
  required Future<MemoryCard> Function(MediaStore media) build,
  Breakpoint breakpoint = Breakpoint.large,
  bool reducedMotion = false,
}) async {
  late MemoryCard card;
  final key = GlobalKey();
  final db = memoryDatabase();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  });
  await tester.runAsync(() async {
    final media = MediaStore(db);
    card = await build(media);
    await CardRepository(db, media).upsert(card);
  });
  tester.view
    ..physicalSize = const Size(_sceneWidth + 48, 520)
    ..devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        if (reducedMotion)
          initialSettingsProvider.overrideWithValue(const SettingsState(reducedMotion: true)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: VesperTheme.dark(),
        home: BreakpointScope(
          breakpoint: breakpoint,
          child: AmbientClockScope(
            child: Scaffold(
              backgroundColor: VesperColors.canvas,
              body: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: RepaintBoundary(
                    key: key,
                    child: SizedBox(
                      width: _sceneWidth,
                      child: IndexCard(cardId: card.id, onTap: () {}),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 200));
  }
  await expectLater(find.byKey(key), matchesGoldenFile('goldens/$golden.png'));
}

void golden(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await withClock(Clock.fixed(_now), () => body(tester));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

MemoryCard _text({DateTime? touched}) => makeCard(
  'text',
  createdAt: _at,
  lastInteractedAt: touched,
  headline: 'The room after rain',
  text:
      'The whole apartment felt rinsed clean. I opened the window and listened to the '
      'gutters for a while, then wrote down what the street smelled like.',
);

Future<MemoryCard> Function(MediaStore) _plain(MemoryCard card) =>
    (_) async => card;

Future<MemoryCard> _imageCard(MediaStore media, {DateTime? touched}) async {
  final stored = await media.put(await bandedPng(), mime: 'image/png');
  return makeCard(
    'image',
    createdAt: _at,
    lastInteractedAt: touched,
    headline: 'Boarding pass',
    text: 'Gate 14, seat 22A.',
  ).copyWith(
    rawInputs: [
      const RawInput(id: 'image_raw', kind: Modality.text, order: 0, text: 'Gate 14, seat 22A.'),
      RawInput(
        id: 'image_img',
        kind: Modality.image,
        order: 1,
        mediaId: stored.id,
        mime: 'image/png',
      ),
    ],
    modalities: const [Modality.text, Modality.image],
  );
}

Future<MemoryCard> _voiceCard(MediaStore media) async {
  final stored = await media.put(
    Uint8List.fromList(List.generate(64, (i) => i)),
    mime: 'audio/webm',
  );
  return makeCard(
    'voice',
    createdAt: _at,
    headline: 'Walk home',
    summary: 'A short recording from the walk home, with the last light between the trees.',
    voice: true,
  ).copyWith(
    rawInputs: [
      RawInput(
        id: 'voice_r0',
        kind: Modality.audio,
        order: 0,
        mediaId: stored.id,
        mime: 'audio/webm',
        durationSec: 72,
      ),
    ],
  );
}

void main() {
  setUpAll(useTolerantGoldens);

  group('Index Card goldens', () {
    golden('text, fresh', (t) => _scene(t, 'card_text_fresh', build: _plain(_text())));

    golden(
      'text, misted',
      (t) => _scene(t, 'card_text_misted', build: _plain(_text(touched: _stale))),
    );

    golden(
      'table',
      (t) => _scene(
        t,
        'card_table',
        build: _plain(
          makeCard(
            'table',
            createdAt: _at,
            headline: 'Laptops compared',
            text: 'Spoken aloud',
          ).copyWith(
            structuredTable: const StructuredTable(
              headers: ['Laptop', 'Price', 'Battery'],
              rows: [
                ['Aero', '1200', '9 hours'],
                ['Slate', '900', '14 hours'],
                ['Bolt', '1500', '11 hours'],
                ['Fourth', '777', '7 hours'],
              ],
            ),
          ),
        ),
      ),
    );

    golden(
      'link',
      (t) => _scene(
        t,
        'card_link',
        build: _plain(
          makeCard(
            'link',
            createdAt: _at,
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
            linkArchives: const [
              LinkArchive(
                url: 'https://www.example.com/boring-mornings',
                title: 'Why quiet mornings work',
                bullets: [],
              ),
            ],
          ),
        ),
      ),
    );

    golden('image, fresh', (t) => _scene(t, 'card_image_fresh', build: _imageCard));

    golden(
      'image, misted (the picture loses some color)',
      (t) => _scene(t, 'card_image_misted', build: (m) => _imageCard(m, touched: _stale)),
    );

    golden(
      'pinned: a small terracotta pin, full clarity however old',
      (t) =>
          _scene(t, 'card_pinned', build: _plain(_text(touched: _stale).copyWith(isPinned: true))),
    );

    // Cursed Embers (spec 03 task 5.2): drawn static (reduced motion) so the frame is
    // deterministic. Calm is 4% terracotta rising from the bottom edge, urgent is 10%.
    golden(
      'ember, calm: three days left',
      (t) => _scene(
        t,
        'card_ember_calm',
        reducedMotion: true,
        build: _plain(_text().copyWith(expiresAt: _now.add(const Duration(days: 3)).toUtc())),
      ),
    );

    golden(
      'ember, urgent: thirty minutes left',
      (t) => _scene(
        t,
        'card_ember_urgent',
        reducedMotion: true,
        build: _plain(_text().copyWith(expiresAt: _now.add(const Duration(minutes: 30)).toUtc())),
      ),
    );
    golden('voice', (t) => _scene(t, 'card_voice', build: _voiceCard));

    golden(
      'failed digestion: raw text readable with the retry icon',
      (t) => _scene(
        t,
        'card_failed',
        build: _plain(
          makeCard(
            'failed',
            createdAt: _at,
            text: 'Remember to call Maya tomorrow about the keys.',
          ).copyWith(digestion: const Digestion(status: DigestionStatus.failed)),
        ),
      ),
    );

    golden(
      'divining',
      (t) => _scene(
        t,
        'card_divining',
        build: _plain(
          makeCard(
            'divining',
            createdAt: _at,
            text: 'Waiting to be digested',
          ).copyWith(digestion: const Digestion(status: DigestionStatus.divining)),
        ),
      ),
    );
  });
}
