import 'dart:io';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart' show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/compile/compile_api.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/compile/compile_controller.dart';
import 'package:vesper/features/compile/selection_controller.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/astral_sea_painter.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// A compile service that answers every request with one prepared document.
class _ScriptedCompile implements CompileApi {
  _ScriptedCompile(this.document);

  final String document;

  @override
  Future<String> compile(CompileRequest request) async => document;
}

/// Spec 04 stage 3 evidence: the Astral Sea (task 9), the Serendipity bottle (task 10) and
/// Compile (task 11). Frames and stills are written only when `VESPER_EVIDENCE_DIR` names an
/// output directory:
///
///     cd app
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase4-stage3 flutter test test/evidence/phase4_stage3_test.dart
///     python ../docs/evidence/phase4-stage3/make_gifs.py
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

  Future<void> settle(WidgetTester tester) async {
    for (var round = 0; round < 2; round++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }
  }

  // Eight themes of nine memories each: enough for real constellations.
  const themes = <String, List<String>>{
    'coffee': ['espresso', 'sleep', 'afternoon', 'cup', 'habit', 'caffeine', 'evening'],
    'writing': ['draft', 'story', 'morning', 'page', 'edit', 'sentence', 'chapter'],
    'rain': ['rain', 'window', 'gutters', 'quiet', 'apartment', 'storm', 'grey'],
    'books': ['book', 'rivers', 'orchard', 'winter', 'reading', 'letters', 'shelf'],
    'work': ['mockups', 'checkout', 'design', 'deadline', 'review', 'icons', 'sprint'],
    'travel': ['flight', 'lisbon', 'harbor', 'ticket', 'gate', 'suitcase', 'morning'],
    'cooking': ['tomatoes', 'roast', 'recipe', 'thyme', 'oven', 'salt', 'kitchen'],
    'hiking': ['trail', 'waterfall', 'loop', 'ridge', 'boots', 'map', 'summit'],
  };

  List<MemoryCard> vault() {
    final cards = <MemoryCard>[];
    var n = 0;
    for (final MapEntry(key: theme, value: words) in themes.entries) {
      for (var i = 0; i < 9; i++) {
        final text =
            '${words[i % 7]} ${words[(i + 2) % 7]} ${words[(i + 4) % 7]} and a thought '
            'about $theme number $i.';
        final base = makeCard(
          '${theme}_$i',
          createdAt: now.subtract(Duration(days: 2 + (n * 5) % 150, hours: n % 9)),
          headline:
              '${theme[0].toUpperCase()}${theme.substring(1)}: ${words[i % 7]} ${words[(i + 1) % 7]}',
          text: text,
        );
        cards.add(
          base.copyWith(
            embedding: HashEmbedding.forText('$theme $theme $text'),
            topicTags: [theme, words[i % 7]],
            entities: [if (i % 4 == 0) const Entity(type: EntityType.person, name: 'Marisol Vega')],
          ),
        );
        n++;
      }
    }
    return cards;
  }

  Future<(VesperDatabase, GlobalKey)> pumpScene(
    WidgetTester tester,
    TestScreen screen, {
    SettingsState settings = const SettingsState(),
    List<Override> overrides = const [],
  }) async {
    final db = memoryDatabase();
    await tester.runAsync(() async {
      await storeAll(CardRepository(db, MediaStore(db)), vault());
      var t = 0;
      Future<void> thread(String a, String b, String type) async {
        final lo = a.compareTo(b) < 0 ? a : b;
        final hi = lo == a ? b : a;
        await db
            .into(db.threads)
            .insert(
              ThreadsCompanion.insert(
                id: 'th_${t++}',
                aId: lo,
                bId: hi,
                sourceCardId: lo,
                type: type,
                explanation: const Value('They read alike.'),
                confidence: 0.84,
                createdAt: now.toUtc(),
                quotes: type == 'contradiction'
                    ? const Value({'sourceSpan': 'coffee', 'targetSpan': 'sleep'})
                    : const Value.absent(),
              ),
            );
      }

      for (final theme in themes.keys) {
        for (var i = 0; i < 8; i += 2) {
          await thread('${theme}_$i', '${theme}_${i + 1}', 'semantic_link');
        }
      }
      await thread('coffee_0', 'rain_3', 'semantic_link');
      await thread('writing_2', 'books_4', 'semantic_link');
      await thread('coffee_5', 'coffee_6', 'contradiction');
      await db
          .into(db.dossiers)
          .insert(
            DossiersCompanion.insert(
              id: 'dossier_marisol',
              name: 'Marisol Vega',
              aliases: const ['Marisol'],
              traits: '[]',
              openActionItemIds: const [],
              lastUpdatedAt: now.toUtc(),
            ),
          );
      for (final c in ['coffee_0', 'coffee_4', 'writing_0', 'books_8', 'work_4', 'travel_0']) {
        await db
            .into(db.dossierMentions)
            .insert(DossierMentionsCompanion.insert(dossierId: 'dossier_marisol', cardId: c));
      }
    });
    final key = GlobalKey();
    await pumpVesper(
      tester,
      screen: screen,
      database: db,
      captureKey: key,
      settings: settings,
      overrides: overrides,
    );
    await settle(tester);
    return (db, key);
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(VesperShell, skipOffstage: false)));

  AstralSeaPainter painter(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((p) => p.painter)
      .whereType<AstralSeaPainter>()
      .single;

  Future<void> openMap(WidgetTester tester) async {
    container(tester).read(routerProvider).go('/astral');
    // The layout runs in a worker isolate here: give it real time.
    await settle(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await settle(tester);
  }

  testWidgets('the Astral Sea, whole and then zoomed in', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.laptop);
      await openMap(tester);
      await save(tester, key, 'astral-sea-1280x720.png');

      final p = painter(tester);
      final target = p.scene.indexOf['books_3']!;
      p.camera.jumpTo(x: p.scene.xs[target], y: p.scene.ys[target], scale: 2.6);
      await tester.pump(const Duration(milliseconds: 100));
      await save(tester, key, 'astral-sea-zoomed-1280x720.png');
    });
  });

  testWidgets('a star previewed, then opened beside the map', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.desktop);
      await openMap(tester);
      final p = painter(tester);
      final id = p.scene.indexOf['writing_3']!;
      p.camera.jumpTo(x: p.scene.xs[id], y: p.scene.ys[id], scale: 1.4);
      await tester.pump(const Duration(milliseconds: 100));
      final origin = tester.getTopLeft(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
      );
      await tester.tapAt(origin + p.camera.toScreen(p.scene.xs[id], p.scene.ys[id]));
      await settle(tester);
      await save(tester, key, 'astral-preview-1440x900.png');
    });
  });

  testWidgets('the Astral Sea on a phone', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.phone);
      await openMap(tester);
      await save(tester, key, 'astral-sea-390x844.png');
    });
  });

  testWidgets('search: highlight the matches and fly to the best one', skip: out == null, (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.laptop);
      await openMap(tester);
      final c = container(tester);
      c.read(searchControllerProvider.notifier).setQuery('trail waterfall');
      await tester.runAsync(() => c.read(searchControllerProvider.notifier).flush());
      // Frames 40 ms apart: the glide is 700 ms, then a moment at rest.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        await save(tester, key, 'frames/fly/${i.toString().padLeft(3, '0')}.png');
      }
      await save(tester, key, 'astral-search-1280x720.png');
    });
  });

  testWidgets('the Serendipity card in the stream', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.laptop);
      await settle(tester);
      await save(tester, key, 'serendipity-card-1280x720.png');
    });
  });

  testWidgets('the Serendipity card on a phone', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.phone);
      await settle(tester);
      await save(tester, key, 'serendipity-card-390x844.png');
    });
  });

  testWidgets('the bottle drifts ashore on the Astral Sea', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.laptop);
      container(tester).read(routerProvider).go('/astral');
      // The layout runs in a worker isolate: give it real time, without moving the clock.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
      await tester.pump(const Duration(milliseconds: 16));
      // 100 ms between frames, played back at 100 ms per frame: the six seconds of the drift.
      for (var i = 0; i < 64; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await save(tester, key, 'frames/bottle/${i.toString().padLeft(3, '0')}.png');
      }
      await save(tester, key, 'astral-bottle-1280x720.png');
      final p = painter(tester);
      final origin = tester.getTopLeft(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is AstralSeaPainter),
      );
      await tester.tapAt(
        origin +
            AstralBottle.restingRect(
              tester.getSize(find.byWidgetPredicate((w) => w is CustomPaint && w.painter == p)),
            ).center,
      );
      await settle(tester);
      await save(tester, key, 'astral-bottle-open-1280x720.png');
    });
  });

  Future<void> compileScene(
    WidgetTester tester,
    TestScreen screen,
    CompileMode mode,
    String document,
    String suffix,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(
        tester,
        screen,
        overrides: [compileApiProvider.overrideWithValue(_ScriptedCompile(document))],
      );
      container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
      await settle(tester);
      // Three memories picked, the way a reader would with the keyboard and a long press.
      final picks = container(tester).read(visibleCardsProvider).value!.take(3);
      container(tester).read(selectionProvider.notifier).addAll([for (final c in picks) c.id]);
      await settle(tester);
      await save(tester, key, 'compile-bar-$suffix.png');
      final button = find.text(mode.label);
      await tester.tap(button);
      await settle(tester);
      await save(tester, key, 'compile-${mode.wire}-$suffix.png');
    });
  }

  testWidgets('Compile: the action bar and a checklist', skip: out == null, (tester) async {
    await compileScene(
      tester,
      TestScreen.laptop,
      CompileMode.checklist,
      '## This week\n- [ ] Pay the deposit by bank transfer [1]\n- [ ] Call Carlos about the lease [2]\n'
          '- [x] Send Marisol the checkout comments [3]\n## Later\n- [ ] Book the print fair stall [1][3]',
      '1280x720',
    );
  });

  testWidgets('Compile: an outline on a phone', skip: out == null, (tester) async {
    await compileScene(
      tester,
      TestScreen.phone,
      CompileMode.outline,
      '# Apartment and drafts\n## Money\n- Deposit is two months of rent [1]\n  - Pay by bank transfer [2]\n'
          '## People\n- Carlos handles the lease [2]\n## Writing\n- Write the first version badly on purpose [3]',
      '390x844',
    );
  });

  testWidgets('reduced motion: still constellations', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(
        tester,
        TestScreen.laptop,
        settings: const SettingsState(reducedMotion: true),
      );
      await openMap(tester);
      expect(painter(tester).clock, isNull);
      await save(tester, key, 'astral-sea-reduced-1280x720.png');
    });
  });
}
