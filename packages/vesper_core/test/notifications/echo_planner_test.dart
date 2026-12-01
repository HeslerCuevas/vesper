import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

/// Spec 05 task 5.1: which memories make a Memory Echo digest. Dates are local calendar dates, so the tests hold in any zone.
void main() {
  final now = DateTime(2026, 12, 1, 9);

  MemoryCard card(
    String id, {
    DateTime? created,
    DateTime? opened,
    DateTime? expires,
    List<Modality> kinds = const [Modality.text],
    List<String> tags = const [],
    String? headline,
  }) {
    final at = (created ?? DateTime(2026, 11, 18, 14)).toUtc();
    return MemoryCard(
      id: id,
      createdAt: at,
      lastInteractedAt: (opened ?? at).toUtc(),
      expiresAt: expires?.toUtc(),
      rawInputs: [RawInput(id: '${id}_r', kind: kinds.first, order: 0, text: 'x')],
      modalities: kinds,
      digestion: const Digestion(status: DigestionStatus.indexed),
      headline: headline ?? 'Headline $id',
      topicTags: tags,
      contextStamp: const ContextStamp(
        dayOfWeek: DayOfWeek.mon,
        timeOfDay: '14:00',
        utcOffsetMinutes: 0,
      ),
    );
  }

  group('EchoPlanner', () {
    MemoryCard saved(String id, int daysAgo, List<String> tags, {Modality kind = Modality.url}) =>
        card(
          id,
          created: now.subtract(Duration(days: daysAgo)),
          tags: tags,
          kinds: [kind],
        );

    test('three unopened links on one topic this week make a digest, newest first', () {
      final digest = EchoPlanner.build(
        cards: [
          saved('a', 5, ['UI design']),
          saved('b', 1, ['ui design']),
          saved('c', 3, ['UI Design', 'color']),
          saved('other', 2, ['cooking']),
        ],
        now: now,
      );
      expect(digest, isNotNull);
      expect(digest!.cardIds, ['b', 'c', 'a']);
      expect(digest.title, 'You saved 3 links about UI design this week');
      expect(digest.contextLine, 'Review them, or compile them into one document.');
    });

    test('two cards are not enough, and opened, old or expiring cards do not count', () {
      expect(
        EchoPlanner.build(
          cards: [
            saved('a', 1, ['x']),
            saved('b', 2, ['x']),
          ],
          now: now,
        ),
        isNull,
      );
      final cards = [
        saved('a', 1, ['x']),
        saved('b', 2, ['x']),
        card('opened', created: now.subtract(const Duration(days: 1)), opened: now, tags: ['x']),
        card('old', created: now.subtract(const Duration(days: 8)), tags: ['x']),
        card(
          'dying',
          created: now.subtract(const Duration(days: 1)),
          tags: ['x'],
          expires: now.add(const Duration(days: 1)),
        ),
      ];
      expect(EchoPlanner.build(cards: cards, now: now), isNull);
    });

    test('mixed formats say memories, and the biggest cluster wins', () {
      final digest = EchoPlanner.build(
        cards: [
          saved('a', 1, ['trip']),
          saved('b', 2, ['trip'], kind: Modality.text),
          saved('c', 3, ['trip'], kind: Modality.image),
          saved('d', 1, ['food']),
          saved('e', 2, ['food']),
          saved('f', 2, ['food']),
          saved('g', 3, ['food']),
        ],
        now: now,
      );
      expect(digest!.title, 'You saved 4 links about food this week');
      final trip = EchoPlanner.build(
        cards: [
          saved('a', 1, ['trip']),
          saved('b', 2, ['trip'], kind: Modality.text),
          saved('c', 3, ['trip'], kind: Modality.image),
        ],
        now: now,
      );
      expect(trip!.title, 'You saved 3 memories about trip this week');
    });

    test('a thread-connected cluster counts even without a shared tag', () {
      MemoryThread thread(String a, String b) => MemoryThread(
        id: '$a$b',
        sourceCardId: a,
        targetCardId: b,
        relationshipType: RelationshipType.semanticLink,
        confidenceScore: 0.8,
        createdAt: now.toUtc(),
      );
      final digest = EchoPlanner.build(
        cards: [saved('a', 1, []), saved('b', 2, []), saved('c', 3, []), saved('z', 1, [])],
        threads: [thread('a', 'b'), thread('b', 'c')],
        now: now,
      );
      expect(digest!.cardIds, ['a', 'b', 'c']);
      expect(digest.fromThread, isTrue);
      expect(digest.title, 'You saved 3 links that belong together this week');
    });

    test('at most once every 3 days', () {
      expect(EchoPlanner.isDue(lastRunAt: null, now: now), isTrue);
      expect(EchoPlanner.isDue(lastRunAt: now.subtract(const Duration(days: 3)), now: now), isTrue);
      expect(
        EchoPlanner.isDue(lastRunAt: now.subtract(const Duration(days: 2, hours: 23)), now: now),
        isFalse,
      );
    });
  });
}
