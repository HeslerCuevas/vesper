import 'dart:math';

import 'package:clock/clock.dart';

/// Universally unique, lexicographically sortable ids (ULID): 10 characters of time in
/// milliseconds and 16 of randomness, in Crockford base 32.
///
/// A command id is made per tap, so two taps in the same millisecond must still differ and
/// stay in order: within one millisecond the random part counts up from the last one.
abstract final class Ulid {
  static const String _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static final Random _secure = _openRandom();

  static Random _openRandom() {
    try {
      return Random.secure();
    } on Object {
      return Random();
    }
  }

  static int _lastMillis = -1;
  static List<int> _lastRandom = List.filled(16, 0);

  /// A new id for [at] (default: the injected `clock`). Pass [random] to make it repeatable.
  static String next({DateTime? at, Random? random}) {
    final millis = (at ?? clock.now()).toUtc().millisecondsSinceEpoch;
    if (random != null) {
      return _encode(millis, List<int>.generate(16, (_) => random.nextInt(32)));
    }
    if (millis <= _lastMillis) {
      // Same millisecond (or the clock stepped back): count up so ids stay unique and sorted.
      final digits = [..._lastRandom];
      _increment(digits);
      _lastRandom = digits;
      return _encode(_lastMillis, digits);
    }
    final digits = List<int>.generate(16, (_) => _secure.nextInt(32));
    _lastMillis = millis;
    _lastRandom = digits;
    return _encode(millis, digits);
  }

  static void _increment(List<int> digits) {
    for (var i = digits.length - 1; i >= 0; i--) {
      if (digits[i] < 31) {
        digits[i]++;
        return;
      }
      digits[i] = 0;
    }
  }

  static String _encode(int millis, List<int> random) {
    var rest = millis;
    final time = List<String>.filled(10, '0');
    for (var i = 9; i >= 0; i--) {
      time[i] = _alphabet[rest % 32];
      rest ~/= 32;
    }
    return '${time.join()}${random.map((d) => _alphabet[d]).join()}';
  }

  /// Whether [id] has the shape of a ULID.
  static bool isValid(String id) => RegExp(r'^[0-7][0-9A-HJKMNP-TV-Z]{25}$').hasMatch(id);
}
