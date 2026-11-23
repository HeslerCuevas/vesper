@Tags(['pbt'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/arbitraries.dart';
import 'support/pbt.dart';

/// Spec 01 task 9.5 / Requirement 6.3: rebasing keeps every relative age, whatever the
/// import date is.
void main() {
  configurePbt();

  final vault = VaultSnapshot.fromJson(
    jsonDecode(File('../../app/assets/seed/guest_vault.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  /// Every card age, deadline distance, slot distance and expiry distance of [v], as
  /// microsecond offsets from its own `generatedAt`.
  List<int> offsets(VaultSnapshot v) {
    int off(DateTime t) => t.difference(v.generatedAt).inMicroseconds;
    return [
      for (final c in v.cards) ...[
        off(c.createdAt),
        off(c.lastInteractedAt),
        if (c.expiresAt != null) off(c.expiresAt!),
      ],
      for (final t in v.threads) off(t.createdAt),
      for (final a in v.actionItems) ...[
        if (a.dueDate != null) off(a.dueDate!),
        if (a.completedAt != null) off(a.completedAt!),
        off(a.createdAt),
        for (final s in a.microSteps)
          if (s.scheduledSlot != null) off(s.scheduledSlot!),
      ],
      for (final d in v.dossiers) off(d.lastUpdatedAt),
      for (final n in v.notifications) off(n.scheduledFor),
    ];
  }

  final baseline = offsets(vault);

  property('property: rebasing to any instant keeps every relative age', () {
    forAll(instantArb(), (now) {
      final rebased = vault.rebasedTo(now);
      expect(rebased.generatedAt, now.toUtc());
      expect(offsets(rebased), baseline);
    });
  });

  property('property: rebasing twice equals rebasing once', () {
    forAll(combine2(instantArb(), instantArb()), (p) {
      final twice = vault.rebasedTo(p.$1).rebasedTo(p.$2);
      expect(twice.toJson(), vault.rebasedTo(p.$2).toJson());
    });
  });

  property('property: the expiring note stays in the future, the same distance away', () {
    forAll(instantArb(), (now) {
      final rebased = vault.rebasedTo(now);
      final expiring = rebased.cards.where((c) => c.expiresAt != null).single;
      final wait = expiring.expiresAt!.difference(now.toUtc());
      expect(wait, greaterThan(Duration.zero));
      expect(wait, lessThanOrEqualTo(const Duration(minutes: 10)));
    });
  });

  property('property: rebasing never adds, drops or reorders content', () {
    forAll(instantArb(), (now) {
      final rebased = vault.rebasedTo(now);
      expect([for (final c in rebased.cards) c.id], [for (final c in vault.cards) c.id]);
      expect(rebased.threads.length, vault.threads.length);
      expect(rebased.actionItems.length, vault.actionItems.length);
      expect(rebased.media, vault.media);
    });
  });

  test('rebasing to its own generatedAt changes nothing', () {
    expect(vault.rebasedTo(vault.generatedAt).toJson(), vault.toJson());
  });
}
