import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/data/search/synthesize_api.dart';
import 'package:vesper/features/search/answer_card.dart';
import 'package:vesper/features/search/answer_controller.dart';
import 'package:vesper/features/search/search_pulse.dart';
import 'package:vesper/features/search/search_results.dart';
import 'package:vesper/features/search/search_threads.dart';
import 'package:vesper/features/stream/stream_chrome.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04 task 5.3: the answer card, its `[n]` badges, and that it is hidden when there is no
/// answer and never offers a follow-up.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

List<MemoryCard> _cards() => [
  for (final (i, title) in [
    'Pricing models for the app',
    'What the competitors charge',
    'Subscription pricing, a second thought',
    'Launch checklist',
  ].indexed)
    makeCard(
      'p$i',
      createdAt: DateTime(2025, 11, 19, 20 - i),
      headline: title,
      text: 'Notes on pricing, number $i. Three tiers and an annual plan.',
    ),
  makeCard(
    'cup',
    createdAt: DateTime(2025, 11, 19, 9),
    headline: 'The blue cup',
    text: 'Found it on the back shelf.',
  ),
];

class _FakeApi implements SynthesizeApi {
  _FakeApi(this.answer);

  /// What it returns; null throws, like an unreachable or failing endpoint.
  List<AnswerBullet>? Function(SynthesisRequest request) answer;
  final requests = <SynthesisRequest>[];
  Completer<void>? gate;

  @override
  Future<List<AnswerBullet>> synthesize(SynthesisRequest request) async {
    requests.add(request);
    await gate?.future;
    final bullets = answer(request);
    if (bullets == null) throw const SynthesizeException('unavailable');
    return bullets;
  }
}

Future<void> _pump(
  WidgetTester tester,
  SynthesizeApi? api, {
  TestScreen screen = TestScreen.desktop,
}) async {
  final db = memoryDatabase();
  final repo = CardRepository(db, MediaStore(db));
  await tester.runAsync(() => storeAll(repo, _cards()));
  await pumpVesper(
    tester,
    screen: screen,
    database: db,
    overrides: [synthesizeApiProvider.overrideWithValue(api)],
  );
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 150));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
  }
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(of: find.byType(SearchField), matching: find.byType(TextField)),
    text,
  );
  await _settle(tester);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SearchField)));

void answer(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => withClock(Clock.fixed(_now), () => body(tester)));

const _question = 'What did I note about pricing?';

void main() {
  answer('a question gets a cited answer above the results', (tester) async {
    final api = _FakeApi(
      (r) => [
        AnswerBullet('Three tiers and an annual plan were the idea.', [1, 2]),
        AnswerBullet('A second thought on subscriptions followed.', [3]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, _question);

    expect(api.requests, hasLength(1));
    final request = api.requests.single;
    expect(request.question, _question);
    expect(request.cards.length, 4, reason: 'the cup does not match');
    expect([for (final c in request.cards) c.ref], [1, 2, 3, 4]);

    expect(find.text('From your vault'), findsOneWidget);
    expect(
      find.textContaining('Three tiers and an annual plan were the idea.', findRichText: true),
      findsOneWidget,
    );
    expect(find.byType(CitationBadge), findsNWidgets(3));
    expect(find.text('[1]'), findsOneWidget);
    // The answer sits above the results.
    expect(
      tester.getTopLeft(find.byType(AnswerCard)).dy,
      lessThan(tester.getTopLeft(find.byType(SearchResultCard).first).dy),
    );
  });

  answer('the client drops citations the request never had, even if the API returns them', (
    tester,
  ) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('Grounded in two cards.', [1, 9, 2]),
        const AnswerBullet('Cites only a card that was never sent.', [11]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, _question);
    final state = _container(tester).read(answerControllerProvider);
    expect(state.status, AnswerStatus.ready);
    expect(state.bullets, hasLength(1));
    expect(state.bullets.single.refs, [1, 2]);
    expect(find.byType(CitationBadge), findsNWidgets(2));
  });

  answer('an answer is hidden when it fails, and the results show normally', (tester) async {
    final api = _FakeApi((r) => null);
    await _pump(tester, api);
    await _search(tester, _question);
    expect(api.requests, hasLength(1));
    expect(find.byType(AnswerCard), findsNothing);
    expect(find.text('From your vault'), findsNothing);
    expect(find.byType(SearchResultCard), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  answer('a card whose bullets all cite nothing valid is hidden', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('Invented.', [12]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, _question);
    expect(find.byType(AnswerCard), findsNothing);
    expect(find.byType(SearchResultCard), findsNWidgets(4));
  });

  answer('a search that is not a question never asks', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('x', [1]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, 'pricing models');
    expect(api.requests, isEmpty);
    expect(find.byType(AnswerCard), findsNothing);
    expect(find.byType(SearchResultCard), findsNWidgets(4));
  });

  answer('without a backend there is no answer card and no error', (tester) async {
    await _pump(tester, null);
    await _search(tester, _question);
    expect(find.byType(AnswerCard), findsNothing);
    expect(find.byType(SearchResultCard), findsNWidgets(4));
  });

  answer('while the answer is on its way the card says so, then shows the bullets', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('Done.', [1]),
      ],
    )..gate = Completer<void>();
    await _pump(tester, api);
    await _search(tester, _question);
    expect(find.text('Reading your memories.'), findsOneWidget);
    expect(find.byType(SearchResultCard), findsNWidgets(4), reason: 'results do not wait');
    api.gate!.complete();
    await _settle(tester);
    expect(find.text('Reading your memories.'), findsNothing);
    expect(find.textContaining('Done.', findRichText: true), findsOneWidget);
  });

  answer('it is single-shot: no follow-up input anywhere in the card', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('Done.', [1]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, _question);
    final card = find.byType(AnswerCard);
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.byType(TextField)), findsNothing);
    expect(find.descendant(of: card, matching: find.byType(EditableText)), findsNothing);
    expect(find.descendant(of: card, matching: find.byType(ElevatedButton)), findsNothing);
    expect(find.textContaining('Ask a follow'), findsNothing);
  });

  answer('the same question is not asked twice', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('Done.', [1]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, _question);
    await _search(tester, '');
    await _search(tester, _question);
    expect(api.requests, hasLength(1));
    expect(find.byType(AnswerCard), findsOneWidget);
  });

  answer('a [n] badge scrolls to the card and pulses it', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('The second source.', [2]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, _question);
    final container = _container(tester);
    expect(container.read(searchPulseProvider), isNull);

    final second = api.requests.single;
    await tester.tap(find.byType(CitationBadge));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 400));
    final pulse = container.read(searchPulseProvider);
    expect(pulse, isNotNull);
    expect(pulse!.cardId, second.idOf(2));

    // It lights, goes dark, lights again, and is over.
    final lit = <bool>[];
    for (var i = 0; i < 20; i++) {
      final p = container.read(searchPulseProvider);
      if (p != null && (lit.isEmpty || lit.last != p.lit)) lit.add(p.lit);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(lit, [true, false, true]);
    expect(container.read(searchPulseProvider), isNull);
  });

  answer('with reduced motion the pulse is held lit, not flashed', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('The second source.', [2]),
      ],
    );
    final db = memoryDatabase();
    await tester.runAsync(() => storeAll(CardRepository(db, MediaStore(db)), _cards()));
    await pumpVesper(
      tester,
      database: db,
      settings: const SettingsState(reducedMotion: true),
      overrides: [synthesizeApiProvider.overrideWithValue(api)],
    );
    await _search(tester, _question);
    await tester.tap(find.byType(CitationBadge));
    await tester.pump(const Duration(milliseconds: 50));
    final container = _container(tester);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(container.read(searchPulseProvider)?.lit, isTrue);
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(container.read(searchPulseProvider), isNull);
  });

  answer('cards cited together get a terracotta thread', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet('Both weigh the price.', [1, 3]),
      ],
    );
    await _pump(tester, api);
    await _search(tester, _question);
    final threads = _container(tester).read(coCitedThreadsProvider);
    final request = api.requests.single;
    final ids = [request.idOf(1)!, request.idOf(3)!]..sort();
    expect(threads.map((t) => (t.a, t.b, t.cited)), [(ids[0], ids[1], true)]);
  });

  answer('on a phone the answer card fits without overflow', (tester) async {
    final api = _FakeApi(
      (r) => [
        const AnswerBullet(
          'A long first bullet that has to wrap onto more than one line on a narrow screen, '
          'with several sources behind it.',
          [1, 2, 3, 4],
        ),
      ],
    );
    await _pump(tester, api, screen: TestScreen.phone);
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pump(const Duration(milliseconds: 400));
    await _search(tester, _question);
    expect(find.byType(AnswerCard), findsOneWidget);
    expect(find.byType(CitationBadge), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
