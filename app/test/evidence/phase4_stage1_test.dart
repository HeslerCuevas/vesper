import 'dart:io';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04 stage 1 evidence (task 4.3): the search surface, the Planchette lock-on and the Astral
/// Threads at 1280x720 and 390x844. Frames and stills are written only when
/// `VESPER_EVIDENCE_DIR` names an output directory:
///
///     cd app
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase4-stage1 flutter test test/evidence/phase4_stage1_test.dart
///     python ../docs/evidence/phase4-stage1/make_gifs.py
void main() {
  final out = Platform.environment['VESPER_EVIDENCE_DIR'];
  final now = DateTime(2025, 11, 19, 21, 30);

  Future<void> save(WidgetTester tester, GlobalKey key, String path) async {
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$path')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  MemoryCard card(String id, String headline, String text, DateTime at, {Vibe? vibe}) => makeCard(
    id,
    createdAt: at,
    headline: headline,
    text: text,
  ).copyWith(moodProfile: vibe == null ? null : MoodProfile(primaryVibe: vibe));

  final cards = [
    card(
      'p1',
      'Pricing models for the app',
      'Three tiers, a free plan, and annual billing with a discount. Ask Carlos about tiers.',
      DateTime(2025, 11, 19, 20, 12),
      vibe: Vibe.inspired,
    ),
    card(
      'p2',
      'What the competitors charge',
      'Most of them sit between nine and fifteen dollars a month. The pricing page of the nearest one hides the annual plan.',
      DateTime(2025, 11, 19, 18, 40),
    ),
    card(
      'p3',
      'Subscription pricing, a second thought',
      'A pay what you want tier might attract the people who would never subscribe. Worth one experiment.',
      DateTime(2025, 11, 19, 9, 5),
      vibe: Vibe.curious,
    ),
    card(
      'p4',
      'Launch checklist',
      'Pricing copy, store screenshots, a short demo clip and the privacy line.',
      DateTime(2025, 11, 18, 17, 20),
    ),
    card(
      'cup',
      'The blue cup',
      'Found it on the back shelf, still carrying the quiet warmth of breakfast.',
      DateTime(2025, 11, 17, 9, 6),
      vibe: Vibe.calm,
    ),
  ];

  Future<GlobalKey> pumpScene(
    WidgetTester tester, {
    required TestScreen screen,
    bool reduced = false,
  }) async {
    final db = memoryDatabase();
    final repo = CardRepository(db, MediaStore(db));
    await tester.runAsync(() async {
      await storeAll(repo, cards);
      // Two Memory Threads between results, so the Astral Threads have something to join.
      for (final (id, a, b) in [('t1', 'p1', 'p2'), ('t2', 'p1', 'p3')]) {
        await db
            .into(db.threads)
            .insert(
              ThreadsCompanion.insert(
                id: id,
                aId: a,
                bId: b,
                sourceCardId: b,
                type: 'semantic_link',
                explanation: const Value('Both weigh what to charge.'),
                confidence: 0.82,
                createdAt: now,
              ),
            );
      }
    });
    final key = GlobalKey();
    await pumpVesper(
      tester,
      screen: screen,
      database: db,
      settings: SettingsState(reducedMotion: reduced),
      captureKey: key,
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 150));
    }
    // Show every memory, not only today's.
    return key;
  }

  Future<void> typeQuery(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(of: find.byType(SearchField), matching: find.byType(TextField)),
      text,
    );
    // Debounce and the SQL, without letting the planchette glide yet.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> run(String name, Future<void> Function() body) async {
    await withClock(Clock.fixed(now), body);
  }

  testWidgets('the planchette glides across the top three results', skip: out == null, (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await run('glide', () async {
      final key = await pumpScene(tester, screen: TestScreen.laptop);
      await typeQuery(tester, 'pricing');
      // Frames 40 ms apart: the glide is 1,260 ms, then a moment at rest.
      for (var i = 0; i < 40; i++) {
        await save(tester, key, 'frames/planchette/${i.toString().padLeft(3, '0')}.png');
        await tester.pump(const Duration(milliseconds: 40));
      }
      await save(tester, key, 'search-results-1280x720.png');
    });
  });

  testWidgets('reduced motion: a static planchette on the first result', skip: out == null, (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await run('reduced', () async {
      final key = await pumpScene(tester, screen: TestScreen.laptop, reduced: true);
      await typeQuery(tester, 'pricing');
      await tester.pump(const Duration(milliseconds: 600));
      await save(tester, key, 'search-results-reduced-motion-1280x720.png');
    });
  });

  testWidgets('filters, vibes and swatches, and the phone layout', skip: out == null, (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await run('filters', () async {
      final key = await pumpScene(tester, screen: TestScreen.laptop);
      await typeQuery(tester, 'pricing ideas from yesterday');
      await tester.pump(const Duration(milliseconds: 1500));
      await save(tester, key, 'search-filters-1280x720.png');
    });
    await run('phone', () async {
      final key = await pumpScene(tester, screen: TestScreen.phone);
      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pump(const Duration(milliseconds: 400));
      await typeQuery(tester, 'pricing');
      await tester.pump(const Duration(milliseconds: 1500));
      await save(tester, key, 'search-results-390x844.png');
    });
  });
}
