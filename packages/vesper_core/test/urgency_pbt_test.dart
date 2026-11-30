@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/arbitraries.dart';
import 'support/pbt.dart';

/// Spec 03 task 5.1: the urgency function behind the Cursed Embers wash and the
/// countdown text. Pure, so these properties run in the VM.
void main() {
  configurePbt();

  final now = DateTime.utc(2026, 11, 29, 12);

  /// A deadline between 12 days ago and 12 days ahead, at second precision.
  final offsetArb = integer(min: -12 * 24 * 3600, max: 12 * 24 * 3600);

  /// Sorted instants a clock walks through, 0 to 30 days apart in total.
  final walkArb = list(integer(min: 0, max: 3 * 3600), minLength: 1, maxLength: 30).map((steps) {
    var t = now;
    return [for (final s in steps) t = t.add(Duration(seconds: s))];
  });

  group('urgencyFor', () {
    test('is calm a day out, urgent at 2 h, and exact at the documented anchors', () {
      Urgency at(Duration left) => urgencyFor(expiresAt: now.add(left), now: now);
      expect(at(const Duration(hours: 24)).level, 0.0);
      expect(at(const Duration(days: 9)).level, 0.0);
      expect(at(const Duration(hours: 2)).level, 1.0);
      expect(at(Duration.zero).level, 1.0);
      expect(at(const Duration(days: -3)).level, 1.0, reason: 'overdue is maximally urgent');
      expect(at(const Duration(hours: 24)).washAlpha, closeTo(0.04, 1e-12));
      expect(at(const Duration(hours: 2)).washAlpha, closeTo(0.10, 1e-12));
      expect(at(const Duration(hours: 24)).period, const Duration(milliseconds: 6000));
      expect(at(const Duration(hours: 2)).period, const Duration(milliseconds: 2400));
      final mid = at(const Duration(hours: 13));
      expect(mid.level, closeTo(0.5, 1e-9), reason: 'smoothstep midpoint');
      expect(mid.washAlpha, closeTo(0.07, 1e-9));
    });

    test('nothing to count down means no wash', () {
      expect(urgencyFor(now: now), Urgency.none);
      expect(urgencyFor(now: now).active, isFalse);
    });

    test('an expiry always shows the wash; a task only within 72 h', () {
      expect(urgencyFor(expiresAt: now.add(const Duration(days: 30)), now: now).active, isTrue);
      expect(urgencyFor(nextDue: now.add(const Duration(hours: 72)), now: now).active, isTrue);
      expect(
        urgencyFor(nextDue: now.add(const Duration(hours: 72, minutes: 1)), now: now).active,
        isFalse,
      );
      expect(urgencyFor(nextDue: now.subtract(const Duration(days: 2)), now: now).active, isTrue);
    });

    test('the sooner of expiry and due date drives the level', () {
      final u = urgencyFor(
        expiresAt: now.add(const Duration(days: 5)),
        nextDue: now.add(const Duration(hours: 1)),
        now: now,
      );
      expect(u.level, 1.0);
    });
  });

  group('formatCountdown', () {
    test('formats days, hours, minutes and mm:ss', () {
      expect(formatCountdown(const Duration(days: 2, hours: 4, minutes: 59)), '2d 4h');
      expect(formatCountdown(const Duration(days: 1)), '1d 0h');
      expect(formatCountdown(const Duration(hours: 3, minutes: 12, seconds: 59)), '3h 12m');
      expect(formatCountdown(const Duration(hours: 1)), '1h 0m');
      expect(formatCountdown(const Duration(minutes: 9, seconds: 41)), '09:41');
      expect(formatCountdown(const Duration(minutes: 59, seconds: 59, milliseconds: 999)), '59:59');
      expect(formatCountdown(const Duration(seconds: 7)), '00:07');
      expect(formatCountdown(Duration.zero), '00:00');
    });

    test('clamps overdue at 00:00 so a negative duration never renders', () {
      expect(formatCountdown(const Duration(seconds: -1)), '00:00');
      expect(formatCountdown(const Duration(days: -40)), '00:00');
      expect(formatCountdown(const Duration(microseconds: -1)), '00:00');
    });
  });

  property('property: urgency never decreases as the clock advances', () {
    forAll(combine3(offsetArb, nullable(offsetArb), walkArb), (p) {
      final (expiryOffset, dueOffset, walk) = p;
      final expiresAt = now.add(Duration(seconds: expiryOffset));
      final nextDue = dueOffset == null ? null : now.add(Duration(seconds: dueOffset));
      var previous = urgencyFor(expiresAt: expiresAt, nextDue: nextDue, now: now);
      for (final t in walk) {
        final u = urgencyFor(expiresAt: expiresAt, nextDue: nextDue, now: t);
        expect(u.level, greaterThanOrEqualTo(previous.level));
        expect(u.washAlpha, greaterThanOrEqualTo(previous.washAlpha));
        expect(u.period, lessThanOrEqualTo(previous.period), reason: 'breathing only speeds up');
        previous = u;
      }
    });
  });

  property('property: level, alpha and period stay in their bounds', () {
    forAll(combine3(nullable(offsetArb), nullable(offsetArb), instantArb()), (p) {
      final (e, d, at) = p;
      final u = urgencyFor(
        expiresAt: e == null ? null : at.add(Duration(seconds: e)),
        nextDue: d == null ? null : at.add(Duration(seconds: d)),
        now: at,
      );
      expect(u.level, inInclusiveRange(0.0, 1.0));
      expect(u.washAlpha, inInclusiveRange(0.04 - 1e-12, 0.10 + 1e-12));
      expect(u.period, greaterThanOrEqualTo(Urgency.urgentPeriod));
      expect(u.period, lessThanOrEqualTo(Urgency.calmPeriod));
      if (e == null && d == null) expect(u.active, isFalse);
    });
  });

  property('property: urgency is maximal under 2 h, overdue included, and zero from 24 h', () {
    forAll(combine2(integer(min: -30 * 24 * 3600, max: 2 * 3600), instantArb()), (p) {
      final (offset, at) = p;
      final u = urgencyFor(
        expiresAt: at.add(Duration(seconds: offset)),
        now: at,
      );
      expect(u.level, 1.0);
      expect(u.washAlpha, closeTo(0.10, 1e-12));
      expect(u.period, const Duration(milliseconds: 2400));
    });
    forAll(combine2(integer(min: 24 * 3600, max: 60 * 24 * 3600), instantArb()), (p) {
      final (offset, at) = p;
      final u = urgencyFor(
        expiresAt: at.add(Duration(seconds: offset)),
        now: at,
      );
      expect(u.level, 0.0);
      expect(u.washAlpha, closeTo(0.04, 1e-12));
    });
  });

  property('property: formatCountdown never prints a sign and has one of three shapes', () {
    forAll(integer(min: -90 * 24 * 3600 * 1000, max: 90 * 24 * 3600 * 1000), (millis) {
      final text = formatCountdown(Duration(milliseconds: millis));
      expect(text, isNot(contains('-')));
      expect(text, matches(RegExp(r'^(\d+d \d{1,2}h|\d{1,2}h \d{1,2}m|\d{2}:\d{2})$')));
      if (millis <= 0) expect(text, '00:00');
    });
  });
}
