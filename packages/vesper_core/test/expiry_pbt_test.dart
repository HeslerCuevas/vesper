@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/arbitraries.dart';
import 'support/pbt.dart';

/// PBT P3a (spec 01 task 3.4): the expiry *policy* never marks a permanent card
/// due, and marks an expiring card due exactly when `expiresAt <= now`, under
/// arbitrary clock sequences (forwards, backwards, equal instants). The stateful
/// sweeper property (P3) lands in spec 03.
void main() {
  configurePbt();

  /// A starting instant plus up to 20 clock jumps of up to ±30 days, including 0.
  final clockWalkArb =
      combine2(
        instantArb(),
        list(integer(min: -30 * 24 * 60, max: 30 * 24 * 60), maxLength: 20),
      ).map((p) {
        var t = p.$1;
        final instants = [t];
        for (final minutes in p.$2) {
          t = t.add(Duration(minutes: minutes));
          instants.add(t);
        }
        return instants;
      });

  property('property: a permanent card is never due, whatever the clock does', () {
    forAll(combine2(memoryCardArb(), clockWalkArb), (p) {
      final card = p.$1.copyWith(expiresAt: null);
      for (final now in p.$2) {
        expect(ExpiryPolicy.isPermanent(card), isTrue);
        expect(ExpiryPolicy.dueForDissolve(card, now: now), isFalse);
        expect(ExpiryPolicy.remaining(card, now: now), isNull);
      }
    });
  });

  property('property: an expiring card is due exactly when expiresAt <= now', () {
    forAll(combine3(memoryCardArb(), instantArb(), clockWalkArb), (p) {
      final (base, expiresAt, walk) = p;
      final card = base.copyWith(expiresAt: expiresAt);
      for (final now in [...walk, expiresAt]) {
        final due = ExpiryPolicy.dueForDissolve(card, now: now);
        expect(due, !expiresAt.isAfter(now), reason: 'expiresAt=$expiresAt now=$now');
        final left = ExpiryPolicy.remaining(card, now: now)!;
        expect(left.isNegative, isFalse);
        expect(left == Duration.zero, due);
      }
    });
  });

  property('property: pinning or editing never changes whether a card is due', () {
    forAll(combine4(memoryCardArb(), boolean(), textArb(maxLength: 40), instantArb()), (p) {
      final (card, pinned, headline, now) = p;
      final edited = card.copyWith(isPinned: pinned, headline: headline);
      expect(
        ExpiryPolicy.dueForDissolve(edited, now: now),
        ExpiryPolicy.dueForDissolve(card, now: now),
      );
    });
  });
}
