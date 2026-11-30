import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/compile/compile_api.dart';
import 'package:vesper/data/compile/markdown_export.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/compile/compile_controller.dart';
import 'package:vesper/features/compile/compile_sheet.dart';
import 'package:vesper/features/compile/selection_bar.dart';
import 'package:vesper/features/compile/selection_controller.dart';
import 'package:vesper/features/inspection/safe_markdown.dart';
import 'package:vesper/features/stream/index_card.dart';
import 'package:vesper/features/stream/stream_providers.dart';
import 'package:vesper/theme/vesper_icons.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';
import '../support/card_factory.dart';

/// Spec 04, task 11: picking memories, Compile, and the result sheet.

// Wednesday, Nov 19 2025, 9:30 PM local.
final _now = DateTime(2025, 11, 19, 21, 30);

final _cards = [
  makeCard(
    'c1',
    createdAt: DateTime(2025, 11, 18, 9),
    headline: 'Pay the deposit',
    text: 'Pay it by transfer.',
  ),
  makeCard(
    'c2',
    createdAt: DateTime(2025, 11, 17, 9),
    headline: 'Call Carlos',
    text: 'About the lease.',
  ),
  makeCard(
    'c3',
    createdAt: DateTime(2025, 11, 16, 9),
    headline: 'Check the lease',
    text: 'Read the notice terms.',
  ),
  makeCard(
    'c4',
    createdAt: DateTime(2025, 11, 15, 9),
    headline: 'A quiet note',
    text: 'Nothing to do.',
  ),
];

class _FakeCompileApi implements CompileApi {
  _FakeCompileApi(this.replies);

  /// Each call takes the next reply: a document, or an exception to throw.
  final List<Object> replies;
  final List<CompileRequest> requests = [];

  @override
  Future<String> compile(CompileRequest request) async {
    requests.add(request);
    final next = replies.length > 1 ? replies.removeAt(0) : replies.first;
    if (next is CompileException) throw next;
    return next as String;
  }
}

class _FakeExporter implements MarkdownExporter {
  final List<({String fileName, String markdown})> saved = [];

  @override
  Future<bool> save({required String fileName, required String markdown}) async {
    saved.add((fileName: fileName, markdown: markdown));
    return true;
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var round = 0; round < 2; round++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(VesperShell, skipOffstage: false)));

Finder _card(String id) => find.byWidgetPredicate((w) => w is IndexCard && w.cardId == id);

Future<void> _ctrlTap(WidgetTester tester, Finder target) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.tap(target);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _settle(tester);
}

void main() {
  late _FakeCompileApi api;
  late _FakeExporter exporter;

  void compile(
    String name,
    Future<void> Function(WidgetTester tester) body, {
    Object reply = '## Plan\n- Pay the deposit by transfer [1]\n- Call Carlos about the lease [2]',
    TestScreen screen = TestScreen.desktop,
  }) => testWidgets(name, (tester) async {
    api = _FakeCompileApi([reply]);
    exporter = _FakeExporter();
    await withClock(Clock.fixed(_now), () async {
      final db = memoryDatabase();
      await tester.runAsync(() async {
        await storeAll(CardRepository(db, MediaStore(db)), _cards);
        await db
            .into(db.threads)
            .insert(
              ThreadsCompanion.insert(
                id: 'th1',
                aId: 'c1',
                bId: 'c2',
                sourceCardId: 'c2',
                type: 'semantic_link',
                confidence: 0.8,
                createdAt: _now.toUtc(),
              ),
            );
        await db
            .into(db.threads)
            .insert(
              ThreadsCompanion.insert(
                id: 'th2',
                aId: 'c2',
                bId: 'c3',
                sourceCardId: 'c3',
                type: 'contradiction',
                confidence: 0.8,
                createdAt: _now.toUtc(),
              ),
            );
      });
      await pumpVesper(
        tester,
        screen: screen,
        database: db,
        overrides: [
          compileApiProvider.overrideWithValue(api),
          markdownExporterProvider.overrideWithValue(exporter),
        ],
      );
      _container(tester).read(streamTabProvider.notifier).select(StreamTab.all);
      await _settle(tester);
      await body(tester);
    });
  });

  group('picking memories', () {
    compile('Ctrl click picks a card, and a plain tap then picks instead of opening', (
      tester,
    ) async {
      final container = _container(tester);
      await _ctrlTap(tester, _card('c1'));
      expect(container.read(selectionProvider), ['c1']);
      final opened = container.read(selectedCardIdProvider);

      await tester.tap(_card('c2'));
      await _settle(tester);
      expect(container.read(selectionProvider), ['c1', 'c2']);
      expect(
        container.read(selectedCardIdProvider),
        opened,
        reason: 'the tap picked, it did not open',
      );

      await tester.tap(_card('c1'));
      await _settle(tester);
      expect(container.read(selectionProvider), ['c2'], reason: 'a second tap drops the pick');
    });

    compile('a long press picks a card on touch', (tester) async {
      await tester.longPress(_card('c3'));
      await _settle(tester);
      expect(_container(tester).read(selectionProvider), ['c3']);
    });

    compile('the X key picks the focused card', (tester) async {
      for (var i = 0; i < 40; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        final focus = FocusManager.instance.primaryFocus;
        if (focus?.context?.findAncestorWidgetOfExactType<IndexCard>() != null) break;
      }
      expect(
        FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<IndexCard>(),
        isNotNull,
        reason: 'tabbing reaches a card',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await _settle(tester);
      expect(_container(tester).read(selectionProvider), hasLength(1));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await _settle(tester);
      expect(_container(tester).read(selectionProvider), isEmpty, reason: 'X again drops it');
    });

    compile('X typed in a text field is a letter, never a pick', (tester) async {
      final field = find.byType(TextField).first;
      await tester.tap(field);
      await tester.pump();
      await tester.enterText(field, 'x marks the spot');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await tester.pump();
      expect(_container(tester).read(selectionProvider), isEmpty);
      expect(focusIsInTextFieldForTest(), isTrue);
    });

    compile('"Select thread" picks the memory and the ones its threads join it to', (tester) async {
      _container(tester).read(selectedCardIdProvider.notifier).select('c2');
      await _settle(tester);
      await tester.tap(find.text('Select thread'));
      await _settle(tester);
      expect(_container(tester).read(selectionProvider).toSet(), {'c1', 'c2', 'c3'});
    });

    compile('a selection holds at most 20', (tester) async {
      final container = _container(tester);
      final selection = container.read(selectionProvider.notifier);
      for (var i = 0; i < 20; i++) {
        expect(selection.toggle('g$i'), isTrue);
      }
      expect(selection.toggle('g20'), isFalse, reason: 'the 21st does not fit');
      expect(container.read(selectionProvider), hasLength(20));
      expect(selection.toggle('g3'), isTrue, reason: 'a pick can still be dropped');
      expect(container.read(selectionProvider), hasLength(19));
    });

    compile('a memory that is gone drops out of the selection', (tester) async {
      final container = _container(tester);
      await _ctrlTap(tester, _card('c4'));
      await _ctrlTap(tester, _card('c3'));
      expect(container.read(selectionProvider), ['c4', 'c3']);
      final db = container.read(databaseProvider);
      await tester.runAsync(() => (db.delete(db.cards)..where((c) => c.id.equals('c4'))).go());
      await _settle(tester);
      expect(container.read(selectionProvider), ['c3']);
    });
  });

  group('the action bar', () {
    compile('shows from two picks, offers the three modes, and Clear and Esc drop the picks', (
      tester,
    ) async {
      expect(find.byType(SelectionBar), findsOneWidget);
      expect(find.text('Checklist'), findsNothing);

      await _ctrlTap(tester, _card('c1'));
      expect(find.text('Outline'), findsNothing, reason: 'one pick is not enough to compile');

      await _ctrlTap(tester, _card('c2'));
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Outline'), findsOneWidget);
      expect(find.text('Checklist'), findsOneWidget);
      expect(find.text('Executive Summary'), findsOneWidget);

      await tester.tap(find.text('Clear'));
      await _settle(tester);
      expect(_container(tester).read(selectionProvider), isEmpty);
      expect(find.text('Checklist'), findsNothing);

      await _ctrlTap(tester, _card('c1'));
      await _ctrlTap(tester, _card('c2'));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(_container(tester).read(selectionProvider), isEmpty);
    });
  });

  group('the result sheet', () {
    compile(
      'compiles the picked memories, renders the document with its sources, and keeps the picks',
      (tester) async {
        await _ctrlTap(tester, _card('c2'));
        await _ctrlTap(tester, _card('c1'));
        await tester.tap(find.text('Checklist'));
        await _settle(tester);

        // The request: the picks, oldest first, numbered from 1.
        expect(api.requests, hasLength(1));
        final request = api.requests.single;
        expect(request.mode, CompileMode.checklist);
        expect([for (final c in request.cards) c.id], ['c2', 'c1']);
        expect([for (final c in request.cards) c.ref], [1, 2]);

        expect(find.byType(CompileSheet), findsOneWidget);
        expect(find.text('From 2 memories.'), findsOneWidget);
        expect(find.textContaining('Pay the deposit by transfer'), findsOneWidget);
        expect(find.text('Sources'), findsOneWidget);
        expect(find.text('[1]'), findsWidgets);
        expect(find.text('Copy'), findsOneWidget);
        expect(find.text('Download .md'), findsOneWidget);

        await tester.tap(
          find.descendant(of: find.byType(CompileSheet), matching: find.byIcon(VesperIcons.close)),
        );
        await _settle(tester);
        expect(find.byType(CompileSheet), findsNothing);
        expect(_container(tester).read(selectionProvider), [
          'c2',
          'c1',
        ], reason: 'closing keeps the picks');
      },
    );

    compile('Copy puts the Markdown on the clipboard and Download saves a .md file', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await _ctrlTap(tester, _card('c1'));
      await _ctrlTap(tester, _card('c2'));
      await tester.tap(find.text('Outline'));
      await _settle(tester);

      await tester.tap(find.text('Copy'));
      await _settle(tester);
      expect(
        copied,
        '## Plan\n- Pay the deposit by transfer [1]\n- Call Carlos about the lease [2]',
      );
      expect(find.text('Copied.'), findsOneWidget);

      await tester.tap(find.text('Download .md'));
      await _settle(tester);
      expect(exporter.saved, hasLength(1));
      expect(exporter.saved.single.fileName, 'Vesper outline 2025-11-19.md');
      expect(exporter.saved.single.markdown, copied);
      expect(find.text('Saved.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });

    compile('a citation opens the memory it cites', (tester) async {
      await _ctrlTap(tester, _card('c1'));
      await _ctrlTap(tester, _card('c2'));
      await tester.tap(find.text('Executive Summary'));
      await _settle(tester);
      // [1] is the older of the two picks: c2.
      await tester.tap(
        find.descendant(of: find.byType(CompileSheet), matching: find.text('[1]')).first,
      );
      await _settle(tester);
      expect(find.byType(CompileSheet), findsNothing);
      expect(_container(tester).read(selectedCardIdProvider), 'c2');
    });

    compile('an error shows inline with Retry, and the selection is kept', (tester) async {
      api.replies
        ..clear()
        ..addAll([
          const CompileException('These memories could not be compiled just now.'),
          '## Plan\n- Pay it [1]\n- Call [2]',
        ]);
      await _ctrlTap(tester, _card('c1'));
      await _ctrlTap(tester, _card('c2'));
      await tester.tap(find.text('Outline'));
      await _settle(tester);
      expect(find.text('These memories could not be compiled just now.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(_container(tester).read(selectionProvider), ['c1', 'c2']);

      await tester.tap(find.text('Retry'));
      await _settle(tester);
      expect(api.requests, hasLength(2));
      expect(find.text('Retry'), findsNothing);
      expect(
        find.descendant(of: find.byType(CompileSheet), matching: find.textContaining('Pay it')),
        findsOneWidget,
      );
      expect(_container(tester).read(selectionProvider), ['c1', 'c2']);
    }, reply: const CompileException('placeholder'));

    compile('a limit that will not lift offers no Retry', (tester) async {
      api.replies
        ..clear()
        ..add(const CompileException('Compile has reached its limit for today.', retryable: false));
      await _ctrlTap(tester, _card('c1'));
      await _ctrlTap(tester, _card('c2'));
      await tester.tap(find.text('Outline'));
      await _settle(tester);
      expect(find.text('Compile has reached its limit for today.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
  });

  group('the HTTP client', () {
    CompileRequest request() => CompileRequest.build(
      mode: CompileMode.outline,
      now: DateTime.utc(2026, 11, 30, 13),
      timezone: 'UTC',
      selected: _cards.take(3).toList(),
      titleOf: (c) => c.headline ?? c.id,
    );

    HttpCompileApi client(http.Response Function(http.Request) respond) =>
        HttpCompileApi(baseUrl: 'https://api.test/', client: MockClient((r) async => respond(r)));

    test(
      'posts the request and returns the document with only the citations that were sent',
      () async {
        late http.Request seen;
        final api = client((r) {
          seen = r;
          return http.Response(
            jsonEncode({'markdown': '## Plan\n- Pay [1, 9]\n- Call [3]\n- Lease [8]'}),
            200,
          );
        });
        final markdown = await api.compile(request());
        expect(seen.url.toString(), 'https://api.test/v1/compile');
        expect((jsonDecode(seen.body) as Map)['mode'], 'outline');
        expect(markdown, '## Plan\n- Pay [1]\n- Call [3]\n- Lease');
      },
    );

    test('a document that cites nothing it was given is an error, not a document', () async {
      final api = client((r) => http.Response(jsonEncode({'markdown': '- Pay [9]'}), 200));
      expect(api.compile(request()), throwsA(isA<CompileException>()));
    });

    test('a 429 says the day is used up and cannot be retried; other failures can', () async {
      expect(
        client((r) => http.Response('{}', 429)).compile(request()),
        throwsA(isA<CompileException>().having((e) => e.retryable, 'retryable', isFalse)),
      );
      expect(
        client((r) => http.Response('{}', 502)).compile(request()),
        throwsA(isA<CompileException>().having((e) => e.retryable, 'retryable', isTrue)),
      );
      expect(
        client((r) => http.Response('not json', 200)).compile(request()),
        throwsA(isA<CompileException>()),
      );
    });
  });

  group('the Markdown the sheet draws', () {
    test('reads task items, nested bullets and citations', () {
      final blocks = parseSafeMarkdown(
        '## Plan\n- [ ] Pay the deposit [1][2]\n- [x] Done\n  - Nested [3]',
      );
      expect(blocks.first, isA<MdHeading>());
      final items = blocks.whereType<MdListItem>().toList();
      expect(items.map((i) => i.task), [false, true, null]);
      expect(items.map((i) => i.depth), [0, 0, 1]);
      expect(
        [for (final s in items.first.spans) s.cite],
        [null, 1, 2],
        reason: 'two markers in a row are two citations',
      );
      expect(items[2].spans.last.cite, 3);
    });

    test('a link and a citation do not get mixed up', () {
      final spans =
          (parseSafeMarkdown('- [the page](https://example.com/a) [4]').single as MdListItem).spans;
      expect(spans.first.link, 'https://example.com/a');
      expect(spans.last.cite, 4);
    });
  });
}

/// Whether the focus is in a text field (mirrors what `X` checks).
bool focusIsInTextFieldForTest() {
  final context = FocusManager.instance.primaryFocus?.context;
  return context != null && context.findAncestorWidgetOfExactType<EditableText>() != null;
}
