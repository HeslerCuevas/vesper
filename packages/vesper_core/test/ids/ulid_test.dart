import 'dart:math';

import 'package:clock/clock.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  test('an id is 26 Crockford characters and starts with the time', () {
    final at = DateTime.utc(2026, 11, 30, 12);
    final id = Ulid.next(at: at, random: Random(7));
    expect(id, hasLength(26));
    expect(Ulid.isValid(id), isTrue);
    // The first ten characters are the same for the same millisecond.
    expect(id.substring(0, 10), Ulid.next(at: at, random: Random(8)).substring(0, 10));
    expect(
      Ulid.next(
        at: at,
        random: Random(7),
      ).compareTo(Ulid.next(at: at.add(const Duration(milliseconds: 1)), random: Random(7))),
      lessThan(0),
    );
  });

  test('taps in the same millisecond, or with a clock that went back, stay unique and sorted', () {
    final ids = <String>[];
    withClock(Clock.fixed(DateTime.utc(2026, 11, 30, 12)), () {
      for (var i = 0; i < 2000; i++) {
        ids.add(Ulid.next());
      }
    });
    withClock(Clock.fixed(DateTime.utc(2026, 11, 30, 11)), () => ids.add(Ulid.next()));
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, ids.toList()..sort());
    expect(ids.every(Ulid.isValid), isTrue);
  });

  test('isValid rejects other shapes', () {
    expect(Ulid.isValid('cmd_123'), isFalse);
    expect(Ulid.isValid('01ARZ3NDEKTSV4RRFFQ69G5FAV'), isTrue);
    expect(Ulid.isValid('01ARZ3NDEKTSV4RRFFQ69G5FAI'), isFalse, reason: 'I is not in the alphabet');
  });
}
