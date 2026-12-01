import 'dart:convert';
import 'dart:io';

import 'package:json_schema/json_schema.dart';
import 'package:vesper_core/vesper_core.dart';

/// Repository `contracts/` directory, resolved from the vesper_core package root.
final Directory contractsDir = Directory('../../contracts');

const _idBase = 'https://schemas.vesper.invalid/v1/';

Map<String, dynamic> readJsonFile(File file) =>
    jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

/// Loads every `*.schema.json` keyed by file name and resolves cross-file refs
/// locally (the `.invalid` host is never fetched).
class ContractSchemas {
  ContractSchemas._(this._raw);

  factory ContractSchemas.load() {
    final raw = <String, Map<String, dynamic>>{};
    for (final f in contractsDir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (name.endsWith('.schema.json')) raw[name] = readJsonFile(f);
    }
    return ContractSchemas._(raw);
  }

  final Map<String, Map<String, dynamic>> _raw;
  final Map<String, JsonSchema> _compiled = {};

  Iterable<String> get names => _raw.keys;

  Map<String, dynamic> raw(String fileName) => _raw[fileName]!;

  JsonSchema schema(String fileName) => _compiled.putIfAbsent(
    fileName,
    () => JsonSchema.create(
      _raw[fileName]!,
      schemaVersion: SchemaVersion.draft7,
      refProvider: RefProvider.sync(_resolve),
    ),
  );

  Map<String, dynamic>? _resolve(String ref) {
    final withoutFragment = ref.split('#').first;
    final name = withoutFragment.startsWith(_idBase)
        ? withoutFragment.substring(_idBase.length)
        : withoutFragment.split('/').last;
    return _raw[name];
  }

  ValidationResults validate(String fileName, Object? instance) =>
      schema(fileName).validate(instance, validateFormats: true);
}

/// Parses a JSON document into the model for the given contract name
/// (schema file name without `.schema.json`).
typedef ModelCodec = ({
  Object Function(Map<String, dynamic>) fromJson,
  Map<String, dynamic> Function(Object) toJson,
});

final Map<String, ModelCodec> modelCodecs = {
  'memory_card': (fromJson: MemoryCard.fromJson, toJson: (o) => (o as MemoryCard).toJson()),
  'memory_thread': (fromJson: MemoryThread.fromJson, toJson: (o) => (o as MemoryThread).toJson()),
  'action_item': (fromJson: ActionItem.fromJson, toJson: (o) => (o as ActionItem).toJson()),
  'insights': (fromJson: InsightsFile.fromJson, toJson: (o) => (o as InsightsFile).toJson()),
  'person_dossier': (
    fromJson: PersonDossier.fromJson,
    toJson: (o) => (o as PersonDossier).toJson(),
  ),
  'notification_event': (
    fromJson: NotificationEvent.fromJson,
    toJson: (o) => (o as NotificationEvent).toJson(),
  ),
  'digest_request': (
    fromJson: DigestRequest.fromJson,
    toJson: (o) => (o as DigestRequest).toJson(),
  ),
  'digest_result': (fromJson: DigestResult.fromJson, toJson: (o) => (o as DigestResult).toJson()),
  'vault_snapshot': (
    fromJson: VaultSnapshot.fromJson,
    toJson: (o) => (o as VaultSnapshot).toJson(),
  ),
};

/// Round-trips a model's JSON through a string, as it travels on the wire.
Map<String, dynamic> wire(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
