import 'dart:convert';
import 'dart:io';

import 'package:json_schema/json_schema.dart';

const _idBase = 'https://schemas.vesper.invalid/v1/';

/// Finds the repository's `contracts/` directory: [explicit] if given, else the first
/// `contracts/vault_snapshot.schema.json` found walking up from [start] and the working
/// directory.
Directory? findContractsDir({String? explicit, required Iterable<Directory> start}) {
  bool has(Directory d) => File('${d.path}/vault_snapshot.schema.json').existsSync();
  if (explicit != null) {
    final dir = Directory(explicit);
    return has(dir) ? dir : null;
  }
  for (final origin in start) {
    var dir = origin.absolute;
    for (var i = 0; i < 8; i++) {
      final candidate = Directory('${dir.path}/contracts');
      if (has(candidate)) return candidate;
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
  }
  return null;
}

/// The contract schemas (Draft-07), resolving cross-file `$ref`s from disk. The
/// `.invalid` host in the `$id`s is never fetched.
class ContractSchemas {
  ContractSchemas._(this._raw);

  factory ContractSchemas.load(Directory dir) {
    final raw = <String, Map<String, dynamic>>{};
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (name.endsWith('.schema.json')) {
        raw[name] = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      }
    }
    return ContractSchemas._(raw);
  }

  final Map<String, Map<String, dynamic>> _raw;
  final Map<String, JsonSchema> _compiled = {};

  JsonSchema _schema(String fileName) => _compiled.putIfAbsent(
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

  /// Validates a decoded JSON document against `vault_snapshot.schema.json`. Returns the
  /// errors (path and message), at most [max] of them.
  List<Map<String, Object?>> validateSnapshot(Object? document, {int max = 50}) {
    final result = _schema('vault_snapshot.schema.json').validate(document, validateFormats: true);
    return [
      for (final e in result.errors.take(max)) {'path': e.instancePath, 'message': e.message},
    ];
  }
}
