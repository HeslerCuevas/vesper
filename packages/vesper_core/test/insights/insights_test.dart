import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../contract/contract_support.dart';

/// The hand-written validator of [InsightsFile] must judge every contract fixture the way the
/// JSON Schema does (the schema side runs in `contract_test.dart` and in the backend).
void main() {
  List<File> fixtures(String kind) =>
      Directory('${contractsDir.path}/fixtures/$kind')
          .listSync()
          .whereType<File>()
          .where((f) => f.uri.pathSegments.last.startsWith('insights.'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  Map<String, dynamic> valid() =>
      readJsonFile(File('${contractsDir.path}/fixtures/valid/insights.nightly_seance.json'));

  group('the contract fixtures', () {
    test('there are fixtures on both sides', () {
      expect(fixtures('valid'), isNotEmpty);
      expect(fixtures('invalid').length, greaterThanOrEqualTo(10));
    });

    for (final file in fixtures('valid')) {
      test('${file.uri.pathSegments.last} parses', () {
        expect(() => InsightsFile.fromJson(readJsonFile(file)), returnsNormally);
      });
    }

    for (final file in fixtures('invalid')) {
      test('${file.uri.pathSegments.last} is rejected, with a reason', () {
        expect(
          () => InsightsFile.fromJson(readJsonFile(file)),
          throwsA(isA<InsightsFormatException>().having((e) => e.problems, 'problems', isNotEmpty)),
        );
      });
    }
  });

  group('reading a file', () {
    test('the nightly Seance fixture becomes typed data', () {
      final file = InsightsFile.fromJson(valid());
      expect(file.vaultVersion, 1);
      expect(file.generatedAt, DateTime.utc(2026, 12, 2, 2, 30));
      expect(file.threads.map((t) => t.relationshipType).toSet(), {RelationshipType.semanticLink});
      expect(file.contradictions.single.quotes?.targetSpan, 'I hate Framework X');
      expect(file.serendipity.single.relationshipType, RelationshipType.serendipity);
      expect(file.dossierTraits.map((t) => t.personName), ['Carlos Mena', 'Carlos']);
      expect(file.echoes.single.cardIds.first, 'card_voice_landing');
      expect(file.isEmpty, isFalse);
      expect(
        InsightsFile.fromJson(
          readJsonFile(File('${contractsDir.path}/fixtures/valid/insights.empty.json')),
        ).isEmpty,
        isTrue,
      );
    });

    test('serendipity is optional', () {
      final doc = valid()..remove('serendipity');
      expect(InsightsFile.fromJson(doc).serendipity, isEmpty);
    });

    test('toJson leaves out null fields and reads back to an equal file', () {
      final file = InsightsFile.fromJson(valid());
      final json = file.toJson();
      expect(jsonEncode(json), isNot(contains('null')));
      expect(InsightsFile.fromJson(json), file);
      expect(InsightsFile.fromJson(json).hashCode, file.hashCode);
    });

    test('a file over 2 MB is refused before it is decoded', () {
      expect(
        () => InsightsFile.parse(' ' * (InsightsFile.maxChars + 1)),
        throwsA(
          isA<InsightsFormatException>().having((e) => e.problems.first, 'first', contains('2 MB')),
        ),
      );
    });

    test('parse takes text, and says so when it is not JSON or not an object', () {
      expect(InsightsFile.parse(jsonEncode(valid())).threads, hasLength(2));
      expect(
        () => InsightsFile.parse('{nope'),
        throwsA(
          isA<InsightsFormatException>().having((e) => e.problems.first, 'first', contains('JSON')),
        ),
      );
      expect(() => InsightsFile.parse('[]'), throwsA(isA<InsightsFormatException>()));
    });
  });

  group('what an insights file can never carry', () {
    test('no cards or raw inputs: an unknown top-level field is rejected', () {
      for (final field in ['cards', 'rawInputs', 'media', 'actionItems', 'userEdited']) {
        final doc = valid()..[field] = <Object?>[];
        expect(
          () => InsightsFile.fromJson(doc),
          throwsA(isA<InsightsFormatException>()),
          reason: field,
        );
      }
    });

    test("no resolution on any thread: it is the person's own decision", () {
      for (final key in ['threads', 'contradictions', 'serendipity']) {
        final doc = valid();
        ((doc[key]! as List).first as Map<String, dynamic>)['resolution'] = {
          'state': 'dismissed',
          'at': '2026-12-02T02:30:00Z',
        };
        expect(
          () => InsightsFile.fromJson(doc),
          throwsA(isA<InsightsFormatException>()),
          reason: key,
        );
      }
    });

    test('a contradiction needs quotes and 0.7 confidence; other threads carry no quotes', () {
      final low = valid();
      ((low['contradictions']! as List).first as Map<String, dynamic>)['confidenceScore'] = 0.69;
      expect(() => InsightsFile.fromJson(low), throwsA(isA<InsightsFormatException>()));

      final at = valid();
      ((at['contradictions']! as List).first as Map<String, dynamic>)['confidenceScore'] = 0.7;
      expect(() => InsightsFile.fromJson(at), returnsNormally);

      final quoted = valid();
      ((quoted['threads']! as List).first as Map<String, dynamic>)['quotes'] = {
        'sourceSpan': 'a',
        'targetSpan': 'b',
      };
      expect(() => InsightsFile.fromJson(quoted), throwsA(isA<InsightsFormatException>()));
    });

    test('a thread of the wrong kind is rejected in each list', () {
      for (final (key, wrong) in [
        ('threads', 'contradiction'),
        ('contradictions', 'semantic_link'),
        ('serendipity', 'semantic_link'),
      ]) {
        final doc = valid();
        ((doc[key]! as List).first as Map<String, dynamic>)['relationshipType'] = wrong;
        expect(
          () => InsightsFile.fromJson(doc),
          throwsA(isA<InsightsFormatException>()),
          reason: key,
        );
      }
    });
  });

  group('limits', () {
    Map<String, dynamic> thread(int i) => {
      'id': 't$i',
      'sourceCardId': 'a$i',
      'targetCardId': 'b$i',
      'relationshipType': 'semantic_link',
      'explanation': 'x',
      'confidenceScore': 0.8,
      'createdAt': '2026-12-02T02:30:00Z',
    };

    test('200 threads are fine, 201 are not', () {
      final doc = valid()..['threads'] = [for (var i = 0; i < 200; i++) thread(i)];
      expect(InsightsFile.fromJson(doc).threads, hasLength(200));
      doc['threads'] = [for (var i = 0; i < 201; i++) thread(i)];
      expect(() => InsightsFile.fromJson(doc), throwsA(isA<InsightsFormatException>()));
    });

    test('text fields are bounded', () {
      final longTrait = valid();
      ((longTrait['dossierTraits']! as List).first as Map<String, dynamic>)['text'] = 'x' * 201;
      expect(() => InsightsFile.fromJson(longTrait), throwsA(isA<InsightsFormatException>()));

      final longExplanation = valid();
      ((longExplanation['threads']! as List).first as Map<String, dynamic>)['explanation'] =
          'x' * 401;
      expect(() => InsightsFile.fromJson(longExplanation), throwsA(isA<InsightsFormatException>()));
    });

    test('a date without a zone is not a date-time', () {
      final doc = valid()..['generatedAt'] = '2026-12-02T02:30:00';
      expect(() => InsightsFile.fromJson(doc), throwsA(isA<InsightsFormatException>()));
    });

    test('the report of problems is capped, so a hostile file cannot flood the screen', () {
      final doc = valid()..['threads'] = [for (var i = 0; i < 100; i++) <String, Object?>{}];
      try {
        InsightsFile.fromJson(doc);
        fail('should throw');
      } on InsightsFormatException catch (e) {
        expect(e.problems.length, lessThanOrEqualTo(20));
      }
    });
  });
}
