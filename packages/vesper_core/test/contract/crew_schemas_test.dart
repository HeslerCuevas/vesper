import 'dart:convert';
import 'dart:io';

import 'package:json_schema/json_schema.dart';
import 'package:test/test.dart';

import 'contract_support.dart';

/// Crew agent output schemas (spec 02 task 4.1). Each `crew/schemas/<agent>.output.schema.json`
/// is the input schema of a forced Bedrock tool, so it must be self-contained. The same fixtures
/// run against the zod mirrors in backend/test/contract.
void main() {
  final schemasDir = Directory('${contractsDir.path}/../crew/schemas');
  const agents = ['archivist', 'seer', 'medium', 'chronomancer', 'oracle'];

  JsonSchema load(String agent) => JsonSchema.create(
    readJsonFile(File('${schemasDir.path}/$agent.output.schema.json')),
    schemaVersion: SchemaVersion.draft7,
  );

  List<File> fixtures(String kind, String agent) =>
      Directory('${schemasDir.path}/fixtures/$kind')
          .listSync()
          .whereType<File>()
          .where((f) => f.uri.pathSegments.last.startsWith('$agent.'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final agent in agents) {
    group(agent, () {
      test('schema is self-contained Draft-07', () {
        final raw = File('${schemasDir.path}/$agent.output.schema.json').readAsStringSync();
        final doc = jsonDecode(raw) as Map<String, dynamic>;
        expect(doc[r'$schema'], 'http://json-schema.org/draft-07/schema#');
        expect(doc['type'], 'object');
        expect(raw, isNot(contains(r'"$ref"')));
        expect(raw, isNot(contains(r'$defs')));
      });

      test('has valid and invalid fixtures', () {
        expect(fixtures('valid', agent), isNotEmpty);
        expect(fixtures('invalid', agent), isNotEmpty);
      });

      for (final f in fixtures('valid', agent)) {
        test('valid ${f.uri.pathSegments.last}', () {
          final result = load(agent).validate(readJsonFile(f), validateFormats: true);
          expect(result.isValid, isTrue, reason: result.errors.join('\n'));
        });
      }

      for (final f in fixtures('invalid', agent)) {
        test('invalid ${f.uri.pathSegments.last}', () {
          final result = load(agent).validate(readJsonFile(f), validateFormats: true);
          expect(result.isValid, isFalse);
        });
      }
    });
  }
}
