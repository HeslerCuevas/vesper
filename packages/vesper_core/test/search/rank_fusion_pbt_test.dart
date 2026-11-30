@Tags(['pbt'])
library;

import 'dart:math';

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/pbt.dart';

/// PBT P10: fused scores stay in [0, 1], the ranking does not depend on the order things
/// arrive in, and an exact keyword hit is always in the results.
void main() {
  configurePbt();

  // Ids c0..c19. Timestamps repeat on purpose, so ties are common.
  String idOf(int i) => 'c${i % 20}';
  DateTime createdAt(String id) =>
      DateTime.utc(2026, 1, 1).add(Duration(hours: (int.tryParse(id.substring(1)) ?? 7) % 5));

  final idsArb = list(integer(min: 0, max: 19), maxLength: 30).map((l) => l.map(idOf).toList());
  final listsArb = combine3(idsArb, idsArb, idsArb).map(
    (t) => [
      RankedList(source: 'lexical', weight: RankFusion.lexicalWeight, ids: t.$1),
      RankedList(source: 'semantic', weight: RankFusion.semanticWeight, ids: t.$2),
      RankedList(source: 'structured', weight: RankFusion.structuredWeight, ids: t.$3),
    ],
  );

  List<FusedResult> fuse(List<RankedList> lists) => RankFusion.fuse(lists, createdAt: createdAt);

  property('property: fused scores stay within [0, 1]', () {
    forAll(listsArb, (lists) {
      for (final r in fuse(lists)) {
        expect(r.score, inInclusiveRange(0.0, 1.0));
      }
    });
  });

  property('property: ranking does not depend on the order the sources arrive in', () {
    forAll(combine2(listsArb, integer(min: 0, max: 1000000)), (p) {
      final (lists, seed) = p;
      final shuffled = [...lists]..shuffle(Random(seed));
      final a = fuse(lists);
      final b = fuse(shuffled);
      expect([for (final r in a) r.id], [for (final r in b) r.id]);
      expect([for (final r in a) r.score], [for (final r in b) r.score]);
    });
  });

  property('property: every returned id appears once, and every input id is returned', () {
    forAll(listsArb, (lists) {
      final out = fuse(lists).map((r) => r.id).toList();
      expect(out.toSet().length, out.length);
      expect(out.toSet(), {for (final l in lists) ...l.ids});
    });
  });

  property('property: an exact keyword hit is always in the results', () {
    forAll(combine2(listsArb, integer(min: 0, max: 29)), (p) {
      final (lists, position) = p;
      // The lexical source found "hit" somewhere in its list.
      final lexical = [...lists.first.ids];
      lexical.insert(min(position, lexical.length), 'hit');
      final withHit = [
        RankedList(source: 'lexical', weight: RankFusion.lexicalWeight, ids: lexical),
        ...lists.skip(1),
      ];
      expect(fuse(withHit).map((r) => r.id), contains('hit'));
    });
  });

  property('property: ties break by newest first, then by id', () {
    forAll(listsArb, (lists) {
      final out = fuse(lists);
      for (var i = 1; i < out.length; i++) {
        final a = out[i - 1];
        final b = out[i];
        expect(a.score, greaterThanOrEqualTo(b.score));
        if (a.score == b.score) {
          final byTime = createdAt(b.id).compareTo(createdAt(a.id));
          expect(byTime < 0 || (byTime == 0 && a.id.compareTo(b.id) < 0), isTrue);
        }
      }
    });
  });

  property('property: first in every source scores exactly 1', () {
    forAll(idsArb, (ids) {
      if (ids.isEmpty) return;
      final lists = [
        for (final (i, w) in [1.0, 1.0, 0.8].indexed)
          RankedList(source: 's$i', weight: w, ids: ids),
      ];
      expect(fuse(lists).first.score, closeTo(1.0, 1e-12));
    });
  });

  test('the worked example: k = 60, weights 1.0 / 1.0 / 0.8', () {
    final out = fuse([
      const RankedList(source: 'lexical', weight: 1, ids: ['c1', 'c2']),
      const RankedList(source: 'semantic', weight: 1, ids: ['c2', 'c3']),
    ]);
    // c2: 1/62 + 1/61. c1: 1/61. c3: 1/62. Ceiling: 2/61.
    expect(out.map((r) => r.id), ['c2', 'c1', 'c3']);
    expect(out[0].score, closeTo((1 / 62 + 1 / 61) / (2 / 61), 1e-12));
    expect(out[0].ranks, {'lexical': 2, 'semantic': 1});
    expect(out[1].score, closeTo(0.5, 1e-12));
  });

  test('a repeated id counts once, at its best rank', () {
    final out = fuse([
      const RankedList(source: 'lexical', weight: 1, ids: ['c1', 'c1', 'c2']),
    ]);
    expect(out.map((r) => r.id), ['c1', 'c2']);
    expect(out[1].ranks['lexical'], 2);
  });

  test('no lists and weightless lists give nothing', () {
    expect(fuse(const []), isEmpty);
    expect(
      fuse([
        const RankedList(source: 'x', weight: 0, ids: ['c1']),
      ]),
      isEmpty,
    );
  });
}
