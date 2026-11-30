import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/seed/seed_importer.dart';
import 'package:vesper/data/settings/settings_repository.dart';
import 'package:vesper/features/search/search_controller.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 04, task 12.1: the seven sample queries of the requirements, run against the Guest Vault
/// as it is imported on different days. Every one must return its intended card or cards, whatever
/// the weekday or the day of the month the vault is opened.
///
/// The queries run through the same controller as the search field: the parser, full-text search,
/// structured scoring and rank fusion. No backend, so no semantic part: the sample queries do not
/// depend on it.
const _seedDir = 'assets/seed';

/// Days that stress the calendar: the first minutes of a month, a Tuesday, a Wednesday just after
/// one, a Monday, a month end, a year turn and a leap day.
final _days = <DateTime>[
  DateTime(2026, 12, 1, 0, 10), // a Tuesday, ten minutes into the month
  DateTime(2026, 12, 2, 9, 30), // the Wednesday after
  DateTime(2026, 12, 7, 18), // a Monday
  DateTime(2026, 12, 8, 12), // a Tuesday: "last Tuesday" is a week back
  DateTime(2026, 12, 31, 23, 50), // a month end
  DateTime(2027, 1, 1, 0, 5), // a year turn
  DateTime(2027, 3, 1, 7), // after a February
  DateTime(2028, 2, 29, 21), // a leap day
  DateTime(2026, 11, 23, 22), // the day the seed was authored
];

Future<void> main() async {
  final seedJson = File('$_seedDir/guest_vault.json').readAsStringSync();

  for (final day in _days) {
    group('the Guest Vault opened on ${day.toIso8601String()}', () {
      late VesperDatabase db;
      late ProviderContainer container;

      setUp(() async {
        db = VesperDatabase(NativeDatabase.memory());
        final cards = CardRepository(db, MediaStore(db));
        final importer = SeedImporter(
          db: db,
          cards: cards,
          media: MediaStore(db),
          settings: SettingsRepository(db),
          loadJson: () async => seedJson,
          loadMedia: (path) async => File('$_seedDir/$path').readAsBytesSync(),
        );
        final result = await withClock(Clock.fixed(day), importer.importIfEmpty);
        expect(result.outcome, SeedOutcome.imported);
        container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
        container.listen(allCardsProvider, (_, _) {});
        container.listen(searchControllerProvider, (_, _) {});
        await container.read(allCardsProvider.future);
      });

      tearDown(() async {
        container.dispose();
        await db.close();
      });

      /// The ids the search returns for [query], best first.
      Future<List<String>> ask(String query) => withClock(Clock.fixed(day), () async {
        final controller = container.read(searchControllerProvider.notifier);
        controller.setQuery(query);
        await controller.flush();
        final ids = [for (final r in container.read(searchControllerProvider).results) r.cardId];
        controller.clear();
        return ids;
      });

      test('"that receipt I saved last Tuesday" finds the framing receipt', () async {
        final ids = await ask('that receipt I saved last Tuesday');
        expect(ids.first, 'card_receipt');
      });

      test('"notes I took at the gym while it was raining" finds the gym note', () async {
        final ids = await ask('notes I took at the gym while it was raining');
        expect(ids.first, 'card_gym');
      });

      test('"ideas about pricing models" finds the pricing note', () async {
        final ids = await ask('ideas about pricing models');
        expect(ids.first, 'card_pricing');
      });

      test('"voice notes mentioning Carlos" finds the voice note and no text note', () async {
        final ids = await ask('voice notes mentioning Carlos');
        expect(ids, ['card_carlos_voice']);
      });

      test('"things that inspired me" finds every memory that read as inspired', () async {
        final cards = await container.read(allCardsProvider.future);
        final inspired = {
          for (final c in cards)
            if (c.moodProfile?.primaryVibe == Vibe.inspired) c.id,
        };
        expect(inspired.length, greaterThanOrEqualTo(3));
        final ids = await ask('things that inspired me');
        expect(ids.toSet(), containsAll(inspired));
        // The ones that read as inspired lead.
        expect(ids.take(inspired.length).toSet(), inspired);
      });

      test('"that dark purple website" finds the dark purple site', () async {
        final ids = await ask('that dark purple website');
        expect(ids.first, 'card_site');
      });

      test(
        '"What are all the restaurant recommendations I saved this month?" lists the three',
        () async {
          final ids = await ask('What are all the restaurant recommendations I saved this month?');
          expect(ids.take(3).toSet(), {
            'card_resto_pilar',
            'card_resto_dumpling',
            'card_resto_mill',
          });
          expect(ids, hasLength(3), reason: 'nothing else was saved this month');
        },
      );
    });
  }
}
