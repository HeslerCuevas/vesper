import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

/// Instants are stored as UTC microseconds since epoch: exact, sortable, indexable.
class UtcMicrosConverter extends TypeConverter<DateTime, int> {
  const UtcMicrosConverter();

  @override
  DateTime fromSql(int fromDb) => DateTime.fromMicrosecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().microsecondsSinceEpoch;
}

/// A JSON object column (value objects that are read whole, never queried).
class JsonMapConverter extends TypeConverter<Map<String, Object?>, String> {
  const JsonMapConverter();

  @override
  Map<String, Object?> fromSql(String fromDb) => jsonDecode(fromDb) as Map<String, Object?>;

  @override
  String toSql(Map<String, Object?> value) => jsonEncode(value);
}

/// A JSON array of strings (tags, ids, modalities).
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) => (jsonDecode(fromDb) as List<Object?>).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// Embedding vectors as little-endian float32 blobs (2 KB for 512 dims).
class Float32BlobConverter extends TypeConverter<Float32List, Uint8List> {
  const Float32BlobConverter();

  @override
  Float32List fromSql(Uint8List fromDb) =>
      Float32List.view(Uint8List.fromList(fromDb).buffer, 0, fromDb.lengthInBytes ~/ 4);

  @override
  Uint8List toSql(Float32List value) =>
      value.buffer.asUint8List(value.offsetInBytes, value.lengthInBytes);
}
