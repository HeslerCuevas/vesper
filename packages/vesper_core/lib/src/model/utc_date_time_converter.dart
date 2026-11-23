import 'package:json_annotation/json_annotation.dart';

/// Serializes every instant as an RFC 3339 UTC string and parses back to UTC.
///
/// All Vesper instants are UTC in memory. Local wall-clock context lives in
/// `ContextStamp` (`timeOfDay`, `utcOffsetMinutes`), never in a local DateTime.
class UtcDateTimeConverter implements JsonConverter<DateTime, String> {
  const UtcDateTimeConverter();

  @override
  DateTime fromJson(String json) => DateTime.parse(json).toUtc();

  @override
  String toJson(DateTime object) => object.toUtc().toIso8601String();
}
