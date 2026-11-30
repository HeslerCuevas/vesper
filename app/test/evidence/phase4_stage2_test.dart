import 'dart:io';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart' show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/fx/phantom_badge.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04 stage 2 evidence: the Filters toggle and muted swatches, Connected memories, the
/// Phantom badge and Ghost card, and People Dossiers. Stills are written only when
/// `VESPER_EVIDENCE_DIR` names an output directory:
///
///     cd app
///     VESPER_EVIDENCE_DIR=../docs/evidence/phase4-stage2 flutter test test/evidence/phase4_stage2_test.dart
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

  const marisol = Entity(type: EntityType.person, name: 'Marisol Vega');
  MemoryCard card(
    String id,
    DateTime at,
    String headline,
    String text, [
    List<Entity> e = const [],
  ]) => makeCard(id, createdAt: at, headline: headline, text: text).copyWith(entities: e);

  final cards = [
    card(
      'c2',
      DateTime(2025, 11, 19, 20),
      'Coffee, again',
      'Honestly, coffee is fine after lunch if I sleep well. Marisol will review the draft.',
      const [marisol],
    ),
    card(
      'c1',
      DateTime(2025, 11, 17, 9),
      'Reading list',
      'Marisol recommended The Design of Everyday Things. Worth a read.',
      const [marisol, Entity(type: EntityType.book, name: 'The Design of Everyday Things')],
    ),
    card(
      'old',
      DateTime(2025, 10, 29, 9),
      'Coffee rule',
      'Rule for the month: no coffee after 3 pm. Sleep comes first.',
    ),
    card(
      'pricing',
      DateTime(2025, 11, 18, 18),
      'Pricing models for the app',
      'Three tiers, a free plan, and annual billing with a discount.',
    ),
  ];

  Future<(VesperDatabase, GlobalKey)> pumpScene(WidgetTester tester, TestScreen screen) async {
    final db = memoryDatabase();
    await tester.runAsync(() async {
      await storeAll(CardRepository(db, MediaStore(db)), cards);
      await db
          .into(db.threads)
          .insert(
            ThreadsCompanion.insert(
              id: 'th_link',
              aId: 'c1',
              bId: 'c2',
              sourceCardId: 'c2',
              type: 'semantic_link',
              explanation: const Value('Both are about Marisol and the draft.'),
              confidence: 0.84,
              createdAt: now.toUtc(),
            ),
          );
      await db
          .into(db.threads)
          .insert(
            ThreadsCompanion.insert(
              id: 'th_coffee',
              aId: 'c2',
              bId: 'old',
              sourceCardId: 'c2',
              type: 'contradiction',
              explanation: const Value('Three weeks ago you decided to stop coffee after 3 pm.'),
              confidence: 0.9,
              createdAt: now.toUtc(),
              quotes: const Value({
                'sourceSpan': 'coffee is fine after lunch',
                'targetSpan': 'no coffee after 3 pm',
              }),
            ),
          );
      await db
          .into(db.dossiers)
          .insert(
            DossiersCompanion.insert(
              id: 'dossier_marisol',
              name: 'Marisol Vega',
              aliases: const ['Marisol'],
              traits: '[{"text":"Prefers morning calls","sourceCardId":"c1"}]',
              openActionItemIds: const [],
              lastUpdatedAt: now.toUtc(),
            ),
          );
      for (final c in ['c1', 'c2']) {
        await db
            .into(db.dossierMentions)
            .insert(DossierMentionsCompanion.insert(dossierId: 'dossier_marisol', cardId: c));
      }
      await db
          .into(db.actionItems)
          .insert(
            ActionItemsCompanion.insert(
              id: 'a1',
              sourceCardId: 'pricing',
              title: 'Send Marisol the draft',
              status: 'open',
              origin: 'scribe',
              appliedCommandIds: const [],
              createdAt: now.toUtc(),
              updatedAt: now.toUtc(),
              dueDate: Value(DateTime(2025, 11, 21, 17).toUtc()),
            ),
          );
    });
    final key = GlobalKey();
    await pumpVesper(tester, screen: screen, database: db, captureKey: key);
    await settle(tester);
    return (db, key);
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(VesperShell)));

  testWidgets('search: Filters folded, then open with the muted swatches', skip: out == null, (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.laptop);
      await tester.enterText(
        find.descendant(of: find.byType(SearchField), matching: find.byType(TextField)),
        'pricing',
      );
      await settle(tester);
      await save(tester, key, 'search-filters-folded-1280x720.png');
      await tester.tap(find.bySemanticsLabel('Filters'));
      await settle(tester);
      await save(tester, key, 'search-filters-open-1280x720.png');
    });
  });

  testWidgets(
    'the inspection view: connected memories, the contradiction, people',
    skip: out == null,
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await withClock(Clock.fixed(now), () async {
        final (_, key) = await pumpScene(tester, TestScreen.desktop);
        container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
        container(tester).read(selectedCardIdProvider.notifier).select('c2');
        await settle(tester);
        await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -420));
        await settle(tester);
        await save(tester, key, 'inspection-slots-1440x900.png');
      });
    },
  );

  testWidgets('the Phantom badge and the Ghost card', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.desktop);
      container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
      await settle(tester);
      await save(tester, key, 'phantom-badge-1440x900.png');
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: const Offset(1, 1));
      await gesture.moveTo(tester.getCenter(find.byType(PhantomBadge).first));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      await save(tester, key, 'ghost-card-1440x900.png');
    });
  });

  testWidgets('people dossiers: the section and a dossier page', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.laptop);
      container(tester).read(routerProvider).go('/dossiers');
      await settle(tester);
      await save(tester, key, 'dossiers-1280x720.png');
      container(tester).read(routerProvider).go('/dossiers/dossier_marisol');
      await settle(tester);
      await save(tester, key, 'dossier-detail-1280x720.png');
    });
  });

  testWidgets('people dossiers on a phone', skip: out == null, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await withClock(Clock.fixed(now), () async {
      final (_, key) = await pumpScene(tester, TestScreen.phone);
      container(tester).read(routerProvider).go('/dossiers');
      await settle(tester);
      await save(tester, key, 'dossiers-390x844.png');
    });
  });
}
