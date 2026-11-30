import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Text;
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/digest/outbox_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/inspection/inspection_view.dart';
import 'package:vesper/features/stream/card_bodies.dart';
import 'package:vesper/features/stream/card_text.dart';
import 'package:vesper/features/stream/divining_line.dart';
import 'package:vesper/features/stream/retry_mark.dart';
import 'package:vesper/features/stream/structured_table_view.dart';
import 'package:vesper/theme/vesper_colors.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 02 tasks 3.2, 3.3 and 8.3: how a digesting, combo or table card looks. The
/// resting Index Card stays calm: a quiet sentence-case line while digesting, at most
/// one restrained icon, and the details in the drawer. No badges, no pills.
void vesperTest(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(
  name,
  (tester) => withClock(Clock.fixed(DateTime(2026, 11, 24, 17)), () => body(tester)),
);

final created = DateTime(2026, 11, 24, 16, 10);

Future<VesperDatabase> pump(WidgetTester tester, List<MemoryCard> cards) async {
  final db = memoryDatabase();
  final repo = CardRepository(db, MediaStore(db));
  await tester.runAsync(() => storeAll(repo, cards));
  await pumpVesper(tester, database: db);
  await settle(tester);
  return db;
}

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

MemoryCard divining(String id, {String? text}) => makeCard(
  id,
  createdAt: created,
  text: text ?? 'Waiting to be digested',
).copyWith(digestion: const Digestion(status: DigestionStatus.divining));

MemoryCard combo() =>
    makeCard('c1', createdAt: created, headline: 'A combo', text: 'Venue').copyWith(
      rawInputs: const [
        RawInput(id: 'c1_r0', kind: Modality.text, order: 0, text: 'Venue'),
        RawInput(id: 'c1_r1', kind: Modality.url, order: 1, sourceUrl: 'https://example.com/a'),
      ],
      modalities: const [Modality.text, Modality.url],
    );

void main() {
  group('Divining line', () {
    vesperTest('only a digesting card shows it, and no badge, pill or caps anywhere', (
      tester,
    ) async {
      final indexed = makeCard(
        'i1',
        createdAt: created.subtract(const Duration(hours: 1)),
        headline: 'Already filed',
        text: 'All done',
      );
      await pump(tester, [divining('d1'), indexed]);

      expect(find.text('Divining...'), findsOneWidget);
      expect(find.byType(DiviningLine), findsOneWidget);
      for (final banned in ['Indexed', 'COMBO', 'TABLE', 'DIVINING', 'Divining']) {
        expect(find.text(banned), findsNothing, reason: banned);
      }
    });

    vesperTest('the line goes away when the card is indexed', (tester) async {
      final card = divining('d1', text: 'Waiting');
      final db = await pump(tester, [card]);
      expect(find.text('Divining...'), findsOneWidget);

      await tester.runAsync(
        () => CardRepository(db, MediaStore(db)).upsert(
          card.copyWith(
            headline: 'Waiting, filed',
            digestion: const Digestion(status: DigestionStatus.indexed),
          ),
        ),
      );
      await settle(tester);
      await settle(tester);
      expect(find.text('Divining...'), findsNothing);
      expect(find.text('Indexed'), findsNothing, reason: 'no permanent badge replaces it');
      expect(find.text('Waiting, filed'), findsWidgets);
    });

    vesperTest('it is muted stone, sentence case, and never dimmer than 4.5:1', (tester) async {
      await pump(tester, [divining('d1')]);
      final text = tester.widget<Text>(find.text('Divining...'));
      expect(text.data, 'Divining...');
      expect(text.data, isNot(text.data!.toUpperCase()));

      // Over a full breath the color moves only from muted stone toward primary text.
      const surface = VesperPalette.surface;
      for (var i = 0; i <= 8; i++) {
        await tester.pump(DiviningLine.period ~/ 8);
        final color = tester.widget<Text>(find.text('Divining...')).style!.color!;
        expect(contrastRatio(color.toARGB32(), surface), greaterThanOrEqualTo(4.5));
      }
    });

    vesperTest('with reduced motion the line is still', (tester) async {
      final db = memoryDatabase();
      await tester.runAsync(() => storeAll(CardRepository(db, MediaStore(db)), [divining('d1')]));
      await pumpVesper(tester, database: db, settings: const SettingsState(reducedMotion: true));
      await settle(tester);
      final before = tester.widget<Text>(find.text('Divining...')).style!.color;
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<Text>(find.text('Divining...')).style!.color, before);
      expect(before, VesperColors.textSecondary);
    });
  });

  group('combo and table', () {
    vesperTest('a combo card carries one restrained icon, a single card none', (tester) async {
      final plain = makeCard(
        'p1',
        createdAt: created.subtract(const Duration(hours: 2)),
        headline: 'Just text',
        text: 'Plain',
      );
      await pump(tester, [combo(), plain]);
      expect(find.byIcon(VesperIcons.combo), findsOneWidget);
      expect(find.text('COMBO'), findsNothing);
    });

    vesperTest('the drawer says what the combo is made of, in one plain sentence', (tester) async {
      await pump(tester, [combo()]);
      expect(find.text('Kept as text and a link.'), findsOneWidget);
    });

    vesperTest('a table card carries the table icon, never a TABLE badge', (tester) async {
      final table = makeCard('t1', createdAt: created, headline: 'Compared', text: 'Two options')
          .copyWith(
            structuredTable: const StructuredTable(
              headers: ['Option', 'Price'],
              rows: [
                ['A', '10'],
                ['B', '12'],
              ],
            ),
          );
      await pump(tester, [table]);
      expect(find.byIcon(VesperIcons.table), findsOneWidget);
      expect(find.text('TABLE'), findsNothing);
      // The card previews the table, and the drawer draws the whole grid itself.
      expect(find.byType(CardTablePreview), findsOneWidget);
      final drawer = find.byType(InspectionView);
      expect(
        find.descendant(of: drawer, matching: find.byType(StructuredTableView)),
        findsOneWidget,
      );
      expect(find.descendant(of: drawer, matching: find.text('Option')), findsOneWidget);
      expect(find.descendant(of: drawer, matching: find.text('12')), findsOneWidget);
    });

    vesperTest('a Brain Dump child names its part and offers to play just that part', (
      tester,
    ) async {
      final db = memoryDatabase();
      final media = MediaStore(db);
      final repo = CardRepository(db, media);
      await tester.runAsync(() async {
        final stored = await media.put(Uint8List.fromList([1, 2, 3]), mime: 'audio/webm');
        RawInput voice(String id) => RawInput(
          id: '${id}_r0',
          kind: Modality.audio,
          order: 0,
          mediaId: stored.id,
          mime: 'audio/webm',
          durationSec: 180,
        );
        await repo.upsert(
          makeCard(
            'm1',
            createdAt: created.subtract(const Duration(hours: 1)),
            headline: 'Walk and talk',
            voice: true,
          ).copyWith(rawInputs: [voice('m1')]),
        );
        await repo.upsert(
          makeCard('m1_b0', createdAt: created, headline: 'Trip planning', voice: true).copyWith(
            rawInputs: [voice('m1_b0')],
            brainDumpParentId: 'm1',
            audioSlice: const AudioSlice(startSec: 42, endSec: 75),
          ),
        );
      });
      await pumpVesper(tester, database: db);
      await settle(tester);
      expect(find.text('A part of a Brain Dump, 0:42 to 1:15.'), findsOneWidget);
      expect(find.text('Play this part'), findsOneWidget);
      final drawer = find.byType(InspectionView);
      expect(find.descendant(of: drawer, matching: find.byIcon(VesperIcons.play)), findsOneWidget);
    });
    test('a summary that only restates the raw words is not shown twice', () {
      final raw = ['The whole apartment felt rinsed clean. I opened the window and listened.'];
      expect(
        restates(raw, 'The apartment felt rinsed clean. I opened the window and listened.'),
        isTrue,
      );
      expect(
        restates(raw, 'Wants a quieter place near the park, budget under 900 dollars.'),
        isFalse,
      );
      expect(restates(const [], 'Anything at all.'), isFalse);
      final card = makeCard(
        'r',
        createdAt: created,
        text: raw.single,
      ).copyWith(summary: 'The apartment felt rinsed clean. I opened the window and listened.');
      expect(cardBody(card), raw);
    });
    test('comboSentence reads naturally', () {
      MemoryCard of(List<Modality> kinds) => makeCard('x', createdAt: created).copyWith(
        rawInputs: [for (final (i, k) in kinds.indexed) RawInput(id: 'x_$i', kind: k, order: i)],
      );
      expect(comboSentence(of([Modality.text])), isNull);
      expect(
        comboSentence(of([Modality.text, Modality.image, Modality.audio])),
        'Kept as text, an image and a voice note.',
      );
      expect(comboSentence(of([Modality.image, Modality.image])), 'Kept as 2 images.');
    });
  });

  group('Retry mark', () {
    vesperTest('shows only on a card with unfinished steps and re-queues just those', (
      tester,
    ) async {
      final db = memoryDatabase();
      final repo = CardRepository(db, MediaStore(db));
      await tester.runAsync(() async {
        await storeAll(repo, [
          makeCard('ok1', createdAt: created, headline: 'All finished', text: 'Fine'),
        ]);
        final card = await repo.insertCapture(
          const CaptureDraft(text: 'Remember to call Maya tomorrow'),
          now: DateTime.utc(2026, 11, 24, 20, 10),
          utcOffset: const Duration(hours: -4),
          id: 'f1',
        );
        await repo.upsert(
          card.copyWith(
            headline: 'Call Maya',
            digestion: const Digestion(
              status: DigestionStatus.indexed,
              failedSteps: [DigestStep.oracle],
            ),
          ),
        );
      });
      await pumpVesper(tester, database: db);
      await settle(tester);

      expect(find.byType(RetryMark), findsOneWidget, reason: 'only the partly digested card');
      expect(find.text('Divining...'), findsNothing);

      await tester.tap(find.byType(RetryMark));
      await settle(tester);

      final job = await tester.runAsync(() => OutboxRepository(db).forCard('f1'));
      expect(job!.steps, [DigestStep.oracle], reason: 'only the failed step is queued again');
      expect(find.text('Divining...'), findsOneWidget);
      expect(find.byType(RetryMark), findsNothing, reason: 'back to quiet Divining...');
    });
  });
}
