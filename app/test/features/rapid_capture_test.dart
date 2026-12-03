import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/app/providers.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/features/capture/capture_controller.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/settings/vault_transfer_providers.dart';

import '../support/app_harness.dart';
import '../support/capture_fakes.dart';

void main() {
  late VesperDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  test('12 notes submitted back to back are all in the vault and in the export', () async {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        recorderServiceProvider.overrideWithValue(FakeRecorder()),
        hapticsProvider.overrideWithValue(FakeHaptics()),
        contextStamperProvider.overrideWithValue(HangingStamper()),
      ],
    );
    addTearDown(c.dispose);
    final controller = c.read(captureControllerProvider.notifier);

    // No awaiting between submits: each one starts while the previous commit is in flight.
    final submits = <Future<String?>>[];
    for (var i = 0; i < 12; i++) {
      controller.setText('Rapid note number $i about topic$i');
      submits.add(controller.submit());
    }
    final ids = (await Future.wait(submits)).whereType<String>().toList();

    expect(ids.toSet(), hasLength(12));
    final stored = await c.read(cardRepositoryProvider).watchAll().first;
    expect(stored.map((card) => card.id).toSet(), ids.toSet());
    expect(c.read(captureControllerProvider).text, isEmpty);

    final export = await c.read(vaultExporterProvider).build();
    expect(export.cards, 12);
  });
}
