import 'dart:io';

import 'package:test/test.dart';

import 'contract_support.dart';

/// Contract tests (spec 01 Requirement 2.3):
/// - every `fixtures/valid` document validates against its Draft-07 schema,
/// - every `fixtures/invalid` document is rejected,
/// - valid documents parse into models, and the models serialize back to JSON
///   that still validates and parses to an equal model.
void main() {
  final schemas = ContractSchemas.load();

  List<File> fixtures(String kind) =>
      Directory('${contractsDir.path}/fixtures/$kind')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  String contractOf(File f) => f.uri.pathSegments.last.split('.').first;

  group('schemas', () {
    test('every schema is Draft-07 and uses definitions, never \$defs', () {
      for (final name in schemas.names) {
        final raw = schemas.raw(name);
        expect(raw[r'$schema'], 'http://json-schema.org/draft-07/schema#', reason: name);
        expect(raw.containsKey(r'$defs'), isFalse, reason: name);
        expect(File('${contractsDir.path}/$name').readAsStringSync(), isNot(contains(r'$defs')));
      }
    });

    test('every schema compiles with local ref resolution', () {
      for (final name in schemas.names) {
        expect(() => schemas.schema(name), returnsNormally, reason: name);
      }
    });

    test('every schema has fixtures on both sides (wire-only contracts included)', () {
      final valid = fixtures('valid').map(contractOf).toSet();
      final invalid = fixtures('invalid').map(contractOf).toSet();
      for (final name in schemas.names) {
        final contract = name.replaceAll('.schema.json', '');
        if (contract == 'common') continue;
        expect(valid, contains(contract), reason: 'no valid fixture for $contract');
        expect(invalid, contains(contract), reason: 'no invalid fixture for $contract');
      }
    });

    test('every model contract has fixtures on both sides', () {
      final valid = fixtures('valid').map(contractOf).toSet();
      final invalid = fixtures('invalid').map(contractOf).toSet();
      for (final contract in modelCodecs.keys) {
        expect(valid, contains(contract), reason: 'no valid fixture for $contract');
        expect(invalid, contains(contract), reason: 'no invalid fixture for $contract');
      }
    });
  });

  group('valid fixtures', () {
    for (final file in fixtures('valid')) {
      final name = file.uri.pathSegments.last;
      final contract = contractOf(file);
      test('$name validates, parses and round-trips', () {
        final doc = readJsonFile(file);
        final result = schemas.validate('$contract.schema.json', doc);
        expect(result.isValid, isTrue, reason: result.errors.join('\n'));

        // Wire-only contracts (HTTP envelopes) have no Dart model yet: schema check only.
        final codec = modelCodecs[contract];
        if (codec == null) return;
        final model = codec.fromJson(doc);
        final reencoded = wire(codec.toJson(model));
        final again = schemas.validate('$contract.schema.json', reencoded);
        expect(again.isValid, isTrue, reason: 'model output invalid:\n${again.errors.join('\n')}');
        expect(codec.fromJson(reencoded), model);
      });
    }
  });

  group('invalid fixtures', () {
    for (final file in fixtures('invalid')) {
      final name = file.uri.pathSegments.last;
      final contract = contractOf(file);
      test('$name is rejected', () {
        final result = schemas.validate('$contract.schema.json', readJsonFile(file));
        expect(result.isValid, isFalse, reason: '$name should break a contract rule');
      });
    }
  });
}
