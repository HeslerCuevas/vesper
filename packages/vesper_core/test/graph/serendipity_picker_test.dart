@Tags(['pbt'])
library;

import 'dart:math';

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// Spec 04, task 10.1: the Serendipity picker is deterministic per day and shuffle count, only pairs
/// an old memory with a recent one inside the similarity band (or across topics that share a
/// person), and never offers a pair twice inside 30 days.
void main() {
  configurePbt();

  final now = DateTime.utc(2026, 11, 30, 15);
  DateTime ago(int days) => now.subtract(Duration(days: days));

  /// A unit vector at [degrees] from the first axis, so the cosine to the first axis is cos().
  List<double> at(double degrees) {
    final r = degrees * pi / 180;
    return [cos(r), sin(r), 0, 0];
  }

  SerendipityCandidate card(
    String id,
    int daysAgo, {
    double? degrees,
    Set<String> entities = const {},
    Set<String> topics = const {},
  }) => SerendipityCandidate(
    id: id,
    createdAt: ago(daysAgo),
    vector: degrees == null ? null : at(degrees),
    model: 'm',
    entities: entities,
    entityLabels: {for (final e in entities) e: e[0].toUpperCase() + e.substring(1)},
    topics: topics,
  );

  group('the pairing rules', () {
    test('a pair in the similarity band qualifies, one at the edges does not', () {
      // cos(60) = 0.5 (too far), cos(50) = 0.643 (in the band), cos(30) = 0.866 (linked already).
      final pairs = SerendipityPicker.eligible(
        candidates: [
          card('old_far', 90, degrees: 60),
          card('old_band', 90, degrees: 50),
          card('old_close', 90, degrees: 30),
          card('new', 2, degrees: 0),
        ],
        now: now,
      );
      expect(pairs.map((p) => p.oldId), ['old_band']);
      expect(pairs.single.basis, SerendipityBasis.similarity);
      expect(pairs.single.cosine, closeTo(0.643, 0.001));
    });

    test('the band is from 0.55 up to, not including, 0.78', () {
      List<String> olds(double degrees) => SerendipityPicker.eligible(
        candidates: [
          card('old', 90, degrees: degrees),
          card('new', 2, degrees: 0),
        ],
        now: now,
      ).map((p) => p.oldId).toList();
      expect(olds(acos(0.55) * 180 / pi - 0.01), ['old']);
      expect(olds(acos(0.55) * 180 / pi + 0.01), isEmpty);
      expect(olds(acos(0.78) * 180 / pi + 0.01), ['old']);
      expect(olds(acos(0.78) * 180 / pi - 0.01), isEmpty);
    });

    test('old means more than 21 days, recent means under 7', () {
      List<String> pairsFor(int oldDays, int newDays) => [
        for (final p in SerendipityPicker.eligible(
          candidates: [card('old', oldDays, degrees: 50), card('new', newDays, degrees: 0)],
          now: now,
        ))
          p.key,
      ];
      expect(pairsFor(22, 6), ['new|old']);
      expect(pairsFor(21, 6), isEmpty, reason: '21 days is not older than 21 days');
      expect(pairsFor(22, 7), isEmpty, reason: '7 days is not under 7 days');
      expect(pairsFor(22, 0), ['new|old']);
    });

    test('a shared person across different topics qualifies without embeddings', () {
      final pairs = SerendipityPicker.eligible(
        candidates: [
          card('old', 100, entities: {'carlos'}, topics: {'rent'}),
          card('new', 1, entities: {'carlos'}, topics: {'music'}),
        ],
        now: now,
      );
      expect(pairs.single.basis, SerendipityBasis.sharedEntity);
      expect(pairs.single.sharedEntity, 'Carlos');
      expect(pairs.single.templateExplanation, 'Both mention Carlos, 3 months apart.');
    });

    test('a shared person on the same topic is the obvious link, not a surprise', () {
      expect(
        SerendipityPicker.eligible(
          candidates: [
            card('old', 100, entities: {'carlos'}, topics: {'rent', 'home'}),
            card('new', 1, entities: {'carlos'}, topics: {'home'}),
          ],
          now: now,
        ),
        isEmpty,
      );
    });

    test('pairs that are linked already are left out', () {
      expect(
        SerendipityPicker.eligible(
          candidates: [card('old', 90, degrees: 50), card('new', 2, degrees: 0)],
          now: now,
          linked: {SerendipityPicker.pairKey('new', 'old')},
        ),
        isEmpty,
      );
    });

    test('vectors of different models are never compared', () {
      final other = SerendipityCandidate(
        id: 'new',
        createdAt: ago(2),
        vector: at(0),
        model: 'other',
      );
      expect(
        SerendipityPicker.eligible(candidates: [card('old', 90, degrees: 50), other], now: now),
        isEmpty,
      );
    });

    test('gaps read the way a person says them', () {
      String gap(int days) => SerendipityPicker.describeGap(Duration(days: days));
      expect(gap(0), '1 day');
      expect(gap(9), '9 days');
      expect(gap(21), '3 weeks');
      expect(gap(90), '3 months');
      expect(gap(400), '13 months');
      expect(gap(800), '2 years');
    });
  });

  group('the no-repeat window', () {
    final candidates = [card('old', 90, degrees: 50), card('new', 2, degrees: 0)];

    test('a pair shown 29 days ago is not offered, one shown 30 days ago is', () {
      List<SerendipityPair> with_(int daysAgo) => SerendipityPicker.eligible(
        candidates: candidates,
        now: now,
        past: [PastPairing('old', 'new', ago(daysAgo))],
      );
      expect(with_(29), isEmpty);
      expect(with_(30), hasLength(1));
      expect(with_(0), isEmpty);
    });

    test('the window counts the pair in either order', () {
      expect(
        SerendipityPicker.eligible(
          candidates: candidates,
          now: now,
          past: [PastPairing('new', 'old', ago(3))],
        ),
        isEmpty,
      );
    });

    test('shuffling again after the first pair was recorded gives another pair, or none', () {
      final many = [
        card('old1', 90, degrees: 50),
        card('old2', 80, degrees: 45),
        card('new1', 2, degrees: 0),
        card('new2', 3, degrees: 3),
      ];
      final past = <PastPairing>[];
      final seen = <String>{};
      for (var shuffle = 0; shuffle < 10; shuffle++) {
        final pair = SerendipityPicker.pick(
          candidates: many,
          now: now,
          dayKey: '2026-11-30',
          shuffleCount: shuffle,
          past: past,
        );
        if (pair == null) break;
        expect(seen.add(pair.key), isTrue, reason: 'no pair twice');
        past.add(PastPairing(pair.oldId, pair.recentId, now));
      }
      expect(seen, isNotEmpty);
      expect(seen.length, lessThanOrEqualTo(4));
    });
  });

  group('the draw', () {
    test('nothing to pair gives nothing', () {
      expect(SerendipityPicker.pick(candidates: const [], now: now, dayKey: '2026-11-30'), isNull);
      expect(
        SerendipityPicker.pick(
          candidates: [card('only', 90, degrees: 0)],
          now: now,
          dayKey: '2026-11-30',
        ),
        isNull,
      );
    });

    test('the same day and shuffle count give the same pair, another shuffle can differ', () {
      final candidates = [
        for (var i = 0; i < 8; i++) card('old$i', 60 + i, degrees: 45 + i * 1.0),
        for (var i = 0; i < 8; i++) card('new$i', 1 + i % 5, degrees: i * 0.5),
      ];
      SerendipityPair? pick(int shuffle) => SerendipityPicker.pick(
        candidates: candidates,
        now: now,
        dayKey: '2026-11-30',
        shuffleCount: shuffle,
      );
      expect(pick(0), pick(0));
      expect({for (var s = 0; s < 12; s++) pick(s)!.key}.length, greaterThan(1));
      final tomorrow = SerendipityPicker.pick(
        candidates: candidates,
        now: now,
        dayKey: '2026-12-01',
      );
      expect(tomorrow, isNotNull);
    });
  });

  group('properties', () {
    final candidateArb = combine3(
      integer(min: 0, max: 15),
      integer(min: 0, max: 120),
      combine2(
        integer(min: -1, max: 90),
        combine2(integer(min: 0, max: 3), integer(min: 0, max: 3)),
      ),
    );
    const names = ['carlos', 'marisol', 'teo', 'lisbon'];
    const topics = ['rent', 'music', 'coffee', 'walks'];

    final poolArb = list(candidateArb, maxLength: 30).map((raw) {
      final byId = <String, SerendipityCandidate>{};
      for (final (n, days, (degrees, (entity, topic))) in raw) {
        final id = 'c${n.toString().padLeft(2, '0')}';
        byId[id] = card(
          id,
          days,
          degrees: degrees < 0 ? null : degrees.toDouble(),
          entities: entity == 0 ? const {} : {names[entity]},
          topics: {topics[topic]},
        );
      }
      return byId.values.toList();
    });

    final pastArb =
        list(
          combine3(integer(min: 0, max: 15), integer(min: 0, max: 15), integer(min: 0, max: 60)),
          maxLength: 10,
        ).map(
          (raw) => [
            for (final (a, b, days) in raw)
              PastPairing(
                'c${a.toString().padLeft(2, '0')}',
                'c${b.toString().padLeft(2, '0')}',
                ago(days),
              ),
          ],
        );

    property(
      'property: every pair is old and recent and connected by the band or a shared person',
      () {
        forAll(poolArb, (pool) {
          final byId = {for (final c in pool) c.id: c};
          for (final pair in SerendipityPicker.eligible(candidates: pool, now: now)) {
            final old = byId[pair.oldId]!;
            final recent = byId[pair.recentId]!;
            expect(now.difference(old.createdAt), greaterThan(SerendipityPicker.oldAfter));
            expect(now.difference(recent.createdAt), lessThan(SerendipityPicker.recentWithin));
            expect(old.id, isNot(recent.id));
            if (pair.basis == SerendipityBasis.similarity) {
              final cosine = HashEmbedding.cosine(old.vector!, recent.vector!);
              expect(cosine, greaterThanOrEqualTo(SerendipityPicker.bandMin));
              expect(cosine, lessThan(SerendipityPicker.bandMax));
            } else {
              expect(old.entities.intersection(recent.entities), isNotEmpty);
              expect(old.topics.intersection(recent.topics), isEmpty);
            }
          }
        });
      },
    );

    property('property: the same draw gives the same pair in any order of the candidates', () {
      forAll(combine2(poolArb, combine2(integer(min: 0, max: 20), integer(min: 0, max: 1000000))), (
        t,
      ) {
        final (pool, (shuffle, seed)) = t;
        final shuffled = [...pool]..shuffle(Random(seed));
        SerendipityPair? run(List<SerendipityCandidate> c) => SerendipityPicker.pick(
          candidates: c,
          now: now,
          dayKey: '2026-11-30',
          shuffleCount: shuffle,
        );
        expect(run(pool), run(shuffled));
        expect(run(pool), run(pool));
      });
    });

    property('property: a pair shown in the last 30 days is never offered', () {
      forAll(combine2(poolArb, pastArb), (t) {
        final (pool, past) = t;
        final blocked = {
          for (final p in past)
            if (now.difference(p.at) < SerendipityPicker.noRepeat)
              SerendipityPicker.pairKey(p.a, p.b),
        };
        for (var shuffle = 0; shuffle < 4; shuffle++) {
          final pair = SerendipityPicker.pick(
            candidates: pool,
            now: now,
            dayKey: '2026-11-30',
            shuffleCount: shuffle,
            past: past,
          );
          if (pair != null) expect(blocked, isNot(contains(pair.key)));
        }
      });
    });

    property('property: a pick is always one of the eligible pairs', () {
      forAll(combine2(poolArb, integer(min: 0, max: 50)), (t) {
        final (pool, shuffle) = t;
        final all = SerendipityPicker.eligible(candidates: pool, now: now);
        final pair = SerendipityPicker.pick(
          candidates: pool,
          now: now,
          dayKey: '2026-11-30',
          shuffleCount: shuffle,
        );
        if (all.isEmpty) {
          expect(pair, isNull);
        } else {
          expect(all, contains(pair));
        }
      });
    });
  });
}
