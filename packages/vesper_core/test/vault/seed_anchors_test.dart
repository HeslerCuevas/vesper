@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// Spec 04, task 12.1: anchored Guest Vault memories land where the sample queries look for them,
/// on any day of the calendar.
void main() {
  configurePbt();

  /// Any moment between 2024 and 2033, as a wall clock in UTC or in the zone of this machine.
  final nowArb = combine2(integer(min: 0, max: 3650 * 24 * 60), integer(min: 0, max: 1)).map((t) {
    final base = DateTime.utc(2024).add(Duration(minutes: t.$1));
    return t.$2 == 0 ? base : base.toLocal();
  });

  QueryPlan parse(String query, DateTime now) =>
      QueryParser().parse(query, now: now, utcOffset: now.timeZoneOffset);

  group('LastWeekday', () {
    test('is the most recent Tuesday before today', () {
      // Wed 2026-12-02, Tue 2026-12-01 and Mon 2026-11-30.
      expect(
        const LastWeekday(DateTime.tuesday, hour: 13).resolve(DateTime.utc(2026, 12, 2, 9)),
        DateTime.utc(2026, 12, 1, 13),
      );
      expect(
        const LastWeekday(DateTime.tuesday, hour: 13).resolve(DateTime.utc(2026, 12, 1, 9)),
        DateTime.utc(2026, 11, 24, 13),
        reason: 'on a Tuesday it is the one a week ago',
      );
      expect(
        const LastWeekday(DateTime.tuesday, hour: 13).resolve(DateTime.utc(2026, 11, 30, 9)),
        DateTime.utc(2026, 11, 24, 13),
      );
    });

    test('lands across a month and a year end', () {
      expect(
        const LastWeekday(DateTime.tuesday).resolve(DateTime.utc(2027, 1, 1, 0, 5)),
        DateTime.utc(2026, 12, 29, 12),
      );
    });
  });

  group('EarlierThisMonth', () {
    test('is inside the month and before now, even in the first minutes of the 1st', () {
      final now = DateTime.utc(2026, 12, 1, 0, 10);
      for (final f in [0.0, 0.2, 0.45, 0.7, 0.99]) {
        final at = EarlierThisMonth(f).resolve(now);
        expect(at.isBefore(now), isTrue, reason: '$f');
        expect(at.isBefore(DateTime.utc(2026, 12, 1)), isFalse, reason: '$f');
      }
    });
  });

  group('the sample queries', () {
    property('property: "last Tuesday" finds the receipt on any day', () {
      forAll(nowArb, (now) {
        final at = SeedAnchors.guestVault['card_receipt']!.resolve(now);
        final plan = parse('that receipt I saved last Tuesday', now);
        expect(plan.timeRange, isNotNull);
        expect(plan.timeRange!.contains(at), isTrue, reason: 'now $now, receipt $at');
        // And it is the day before today at the earliest, a week back at the latest.
        final age = now.toUtc().difference(at);
        expect(age, greaterThan(Duration.zero));
        expect(age, lessThan(const Duration(days: 8)));
      });
    });

    property('property: "this month" finds every restaurant note on any day', () {
      forAll(nowArb, (now) {
        final plan = parse('What are all the restaurant recommendations I saved this month?', now);
        expect(plan.timeRange, isNotNull);
        for (final id in ['card_resto_pilar', 'card_resto_dumpling', 'card_resto_mill']) {
          final at = SeedAnchors.guestVault[id]!.resolve(now);
          expect(plan.timeRange!.contains(at), isTrue, reason: '$id at $at, now $now');
          expect(at.isAfter(now.toUtc()), isFalse, reason: '$id is not in the future');
        }
      });
    });
  });

  group('DaysAhead', () {
    test('is the given wall-clock time that many calendar days on', () {
      expect(
        const DaysAhead(2, hour: 20).resolve(DateTime.utc(2026, 12, 30, 3, 5)),
        DateTime.utc(2027, 1, 1, 20),
        reason: 'across a year end',
      );
      expect(
        const DaysAhead(2, hour: 20).resolve(DateTime.utc(2028, 2, 28, 23, 59)),
        DateTime.utc(2028, 3, 1, 20),
        reason: 'across a leap day',
      );
    });

    property('property: the concert is always two days off at 8 PM, on any day', () {
      forAll(nowArb, (now) {
        final at = SeedAnchors.guestVaultActions['task_concert']!.resolve(now);
        final wall = now.isUtc ? at : at.toLocal();
        final today = DateTime.utc(now.year, now.month, now.day);
        final that = DateTime.utc(wall.year, wall.month, wall.day);
        expect(that.difference(today).inDays, 2, reason: 'now $now, concert $at');
        expect(wall.hour, 20);
        expect(wall.minute, 0);
        expect(at.isAfter(now.toUtc()), isTrue);
      });
    });
  });

  group('anchoredTo', () {
    MemoryCard card(String id, DateTime at) => MemoryCard(
      id: id,
      createdAt: at,
      lastInteractedAt: at.add(const Duration(hours: 1)),
      rawInputs: const [],
      modalities: const [Modality.text],
      digestion: Digestion(
        status: DigestionStatus.indexed,
        updatedAt: at.add(const Duration(seconds: 9)),
      ),
      contextStamp: const ContextStamp(
        dayOfWeek: DayOfWeek.mon,
        timeOfDay: '10:00',
        utcOffsetMinutes: -240,
        timezone: 'America/Santo_Domingo',
      ),
    );

    test('moves only the anchored memories, with their gaps and their context stamp', () {
      final generated = DateTime.utc(2026, 11, 23, 22);
      final vault = VaultSnapshot(
        generatedAt: generated,
        cards: [
          card('card_receipt', DateTime.utc(2026, 11, 2, 13)),
          card('other', DateTime.utc(2026, 11, 20)),
        ],
      );
      final now = DateTime.utc(2026, 12, 3, 15); // a Thursday
      final out = vault.anchoredTo(now);
      final receipt = out.cards.firstWhere((c) => c.id == 'card_receipt');
      expect(receipt.createdAt, DateTime.utc(2026, 12, 1, 13));
      expect(receipt.lastInteractedAt, DateTime.utc(2026, 12, 1, 14), reason: 'the gap is kept');
      expect(receipt.digestion.updatedAt, DateTime.utc(2026, 12, 1, 13, 0, 9));
      expect(receipt.contextStamp.dayOfWeek, DayOfWeek.tue);
      expect(receipt.contextStamp.timeOfDay, '13:00');
      expect(receipt.contextStamp.utcOffsetMinutes, 0);
      expect(receipt.contextStamp.timezone, isNull);
      expect(out.cards.firstWhere((c) => c.id == 'other').createdAt, DateTime.utc(2026, 11, 20));
    });

    test('a vault without the anchored memories is left alone', () {
      final vault = VaultSnapshot(
        generatedAt: DateTime.utc(2026, 11, 23),
        cards: [card('x', DateTime.utc(2026, 11, 1))],
      );
      expect(
        vault.anchoredTo(DateTime.utc(2027)).cards.single.createdAt,
        DateTime.utc(2026, 11, 1),
      );
    });
  });
}
