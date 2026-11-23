@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'contract/contract_support.dart';
import 'support/arbitraries.dart';
import 'support/pbt.dart';

/// PBT P9 (spec 01 design §Correctness Properties): serialization is lossless and
/// every model serializes to JSON that conforms to its Draft-07 contract.
void main() {
  configurePbt();
  final schemas = ContractSchemas.load();

  void roundTrips<T extends Object>(
    String contract,
    Arbitrary<T> arb,
    Map<String, dynamic> Function(T) toJson,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    property('property: $contract json round-trip is lossless and conforms', () {
      forAll(arb, (value) {
        final json = wire(toJson(value));
        final result = schemas.validate('$contract.schema.json', json);
        expect(result.isValid, isTrue, reason: '${result.errors.join('\n')}\n$json');
        expect(fromJson(json), value);
      });
    });
  }

  roundTrips('memory_card', memoryCardArb(), (v) => v.toJson(), MemoryCard.fromJson);
  roundTrips('memory_thread', memoryThreadArb(), (v) => v.toJson(), MemoryThread.fromJson);
  roundTrips('action_item', actionItemArb(), (v) => v.toJson(), ActionItem.fromJson);
  roundTrips('person_dossier', personDossierArb(), (v) => v.toJson(), PersonDossier.fromJson);
  roundTrips(
    'notification_event',
    notificationArb(),
    (v) => v.toJson(),
    NotificationEvent.fromJson,
  );
  roundTrips('digest_request', digestRequestArb(), (v) => v.toJson(), DigestRequest.fromJson);
  roundTrips('digest_result', digestResultArb(), (v) => v.toJson(), DigestResult.fromJson);
  roundTrips('vault_snapshot', vaultSnapshotArb(), (v) => v.toJson(), VaultSnapshot.fromJson);
}
