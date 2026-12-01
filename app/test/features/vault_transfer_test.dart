import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/app/router.dart';
import 'package:vesper/app/shell/vesper_shell.dart';
import 'package:vesper/data/vault/vault_archive_saver.dart';
import 'package:vesper/features/settings/vault_transfer_providers.dart';
import 'package:vesper/features/settings/vault_transfer_rows.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/app_harness.dart';

/// Spec 06 task 3.2, Requirements 5.1 and 5.3: Settings offers "Export vault" and "Import
/// insights", and tells the person what happened.
class _FakeSaver implements VaultArchiveSaver {
  _FakeSaver({this.saves = true});

  final bool saves;
  String? fileName;
  Uint8List? bytes;

  @override
  Future<bool> save({required String fileName, required Uint8List bytes}) async {
    this.fileName = fileName;
    this.bytes = bytes;
    return saves;
  }
}

/// A picker that decides what to hand over when the button is pressed, so a test can build the
/// file from cards that exist by then.
class _FakePicker implements InsightsFilePicker {
  _FakePicker([this.onPick]);

  final Future<PickedInsights?> Function()? onPick;
  int picks = 0;

  @override
  Future<PickedInsights?> pick() async {
    picks++;
    return onPick?.call();
  }
}

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<ProviderContainer> pumpSettings(
  WidgetTester tester, {
  VaultArchiveSaver? saver,
  InsightsFilePicker? picker,
  TestScreen screen = TestScreen.desktop,
}) async {
  await pumpVesper(
    tester,
    screen: screen,
    overrides: [
      vaultArchiveSaverProvider.overrideWithValue(saver ?? _FakeSaver()),
      insightsFilePickerProvider.overrideWithValue(picker ?? _FakePicker()),
    ],
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(VesperShell)));
  await tester.runAsync(() => container.read(seedImporterProvider).importIfEmpty());
  await settle(tester);
  container.read(routerProvider).go('/settings');
  await settle(tester);
  return container;
}

Future<void> press(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

void main() {
  testWidgets('Settings lists both actions, in quiet words', (tester) async {
    await pumpSettings(tester);
    for (final text in [
      ExportVaultRow.title,
      ExportVaultRow.button,
      ImportInsightsRow.title,
      ImportInsightsRow.button,
    ]) {
      await tester.ensureVisible(find.text(text));
      expect(find.text(text), findsOneWidget, reason: text);
      expect(text, isNot(text.toUpperCase()), reason: 'no all-caps labels');
    }
  });

  testWidgets('both actions are reachable on a phone', (tester) async {
    await pumpSettings(tester, screen: TestScreen.phone);
    for (final text in [ExportVaultRow.button, ImportInsightsRow.button]) {
      await tester.ensureVisible(find.text(text));
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('Export vault saves one zip of the Guest Vault and says how much', (tester) async {
    final saver = _FakeSaver();
    final container = await pumpSettings(tester, saver: saver);
    await press(tester, ExportVaultRow.button);

    expect(saver.fileName, matches(RegExp(r'^Vesper vault \d{4}-\d{2}-\d{2}\.zip$')));
    final zip = ZipDecoder().decodeBytes(saver.bytes!);
    final snapshot = VaultSnapshot.fromJson(
      jsonDecode(utf8.decode(zip.findFile('vault.json')!.content)) as Map<String, dynamic>,
    );
    expect(snapshot.cards, isNotEmpty);
    expect(VaultInvariants.check(snapshot), isEmpty, reason: 'the Guest Vault exports cleanly');
    for (final entry in snapshot.media) {
      expect(zip.findFile(entry.path), isNotNull, reason: entry.path);
    }
    final count = await tester.runAsync(() => container.read(cardRepositoryProvider).count());
    expect(snapshot.cards, hasLength(count!));
    expect(find.textContaining('Exported $count memories'), findsOneWidget);
  });

  testWidgets('a cancelled save says so', (tester) async {
    await pumpSettings(tester, saver: _FakeSaver(saves: false));
    await press(tester, ExportVaultRow.button);
    expect(find.text('Export cancelled.'), findsOneWidget);
  });

  testWidgets('Import insights adds what the file holds and reports the counts', (tester) async {
    late ProviderContainer container;
    final picker = _FakePicker(() async {
      final cards = await container.read(allCardsProvider.future);
      final first = cards.first.id;
      final last = cards.last.id;
      final file = InsightsFile(
        generatedAt: DateTime.utc(2026, 12, 2, 2, 30),
        vaultVersion: 1,
        threads: [
          MemoryThread(
            id: 'thread_x',
            sourceCardId: first,
            targetCardId: last,
            relationshipType: RelationshipType.semanticLink,
            explanation: 'The crew saw it.',
            confidenceScore: 0.9,
            createdAt: DateTime.utc(2026, 12, 2, 2, 30),
          ),
        ],
        echoes: [
          InsightEcho(
            title: 'A nudge',
            contextLine: 'These belong together.',
            cardIds: [first, last],
          ),
        ],
      );
      return PickedInsights(name: 'night.vesper-insights.json', text: jsonEncode(file.toJson()));
    });
    container = await pumpSettings(tester, picker: picker);

    await press(tester, ImportInsightsRow.button);
    expect(find.text('Imported 1 thread, 1 Memory Echo.'), findsOneWidget);

    // The same file again adds nothing.
    await press(tester, ImportInsightsRow.button);
    expect(find.textContaining('Nothing new to import.'), findsOneWidget);
    expect(picker.picks, 2);
  });

  testWidgets('cancelling the file dialog says nothing and changes nothing', (tester) async {
    final picker = _FakePicker(() async => null);
    await pumpSettings(tester, picker: picker);
    await press(tester, ImportInsightsRow.button);
    expect(picker.picks, 1);
    expect(find.textContaining('Imported'), findsNothing);
    expect(find.textContaining('not a Vesper insights file'), findsNothing);
  });

  testWidgets('a file that is not an insights file is refused with the reason', (tester) async {
    final picker = _FakePicker(
      () async => PickedInsights(
        name: 'vault.json',
        text: jsonEncode({'schemaVersion': 1, 'cards': <Object?>[]}),
      ),
    );
    final container = await pumpSettings(tester, picker: picker);
    final before = await tester.runAsync(() => container.read(cardRepositoryProvider).count());
    await press(tester, ImportInsightsRow.button);
    expect(find.textContaining('That is not a Vesper insights file'), findsOneWidget);
    expect(find.textContaining('Nothing was changed.'), findsOneWidget);
    expect(await tester.runAsync(() => container.read(cardRepositoryProvider).count()), before);
  });
}
