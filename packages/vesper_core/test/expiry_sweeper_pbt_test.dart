@Tags(['pbt'])
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:kiri_check/stateful_test.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import 'support/arbitraries.dart';
import 'support/in_memory_vault.dart';
import 'support/pbt.dart';

/// PBT P3, stateful (spec 03 task 6.3, Requirement 4.5, GR-03).
///
/// A model of the vault (cards with an optional expiry, and a clock) is driven with random
/// commands against the in-memory repository, which has the app repository's deletion
/// contract. Whatever the sequence:
///
/// - a card with no expiry is never deleted, however far the clock moves, forwards or
///   backwards, and whatever is pinned, edited or cleared around it;
/// - a card with an expiry is deleted by the first sweep at or after its expiry, exactly
///   once, and a second sweep deletes nothing;
/// - nothing is deleted early, and a direct delete of a permanent or unexpired card is refused;
/// - after every command no thread, action item, dossier mention or notification points at
///   a card that is gone.
void main() {
  configurePbt();

  property('property P3: only expired cards are swept, once, with no dangling dependents', () {
    // KIRI_RUNS (100 locally, 300 in CI) is the number of command sequences.
    runBehavior(_SweeperBehavior(), maxCycles: KiriCheck.maxExamples, maxSteps: 40);
  });

  group('the in-memory repository contract', () {
    final t0 = DateTime.utc(2026, 11, 29, 12);

    test('refuses a permanent card at any clock value', () {
      final vault = InMemoryVault()..add(InMemoryVault.newCard('p', now: t0));
      for (final days in [-400, -1, 0, 1, 4000]) {
        expect(
          () => vault.deleteExpiredCard('p', t0.add(Duration(days: days))),
          throwsA(isA<PermanentDeletion>()),
        );
      }
      expect(vault.cards, contains('p'));
    });

    test('refuses an unexpired card, deletes at the exact instant, then is a no-op', () {
      final expiry = t0.add(const Duration(minutes: 8));
      final vault = InMemoryVault()..add(InMemoryVault.newCard('e', now: t0, expiresAt: expiry));
      expect(
        () => vault.deleteExpiredCard('e', expiry.subtract(const Duration(microseconds: 1))),
        throwsA(isA<NotYetExpired>()),
      );
      expect(vault.deleteExpiredCard('e', expiry), isTrue);
      expect(vault.deleteExpiredCard('e', expiry), isFalse);
      expect(vault.deletions, hasLength(1));
    });

    test('cascades to every dependent and leaves the other cards alone', () {
      final vault = InMemoryVault()
        ..add(InMemoryVault.newCard('keep', now: t0))
        ..add(
          InMemoryVault.newCard('go', now: t0, expiresAt: t0.add(const Duration(hours: 1))),
          linkedTo: 'keep',
        );
      expect(vault.threads, hasLength(1));
      vault.sweep(t0.add(const Duration(hours: 2)));
      expect(vault.cards.keys, ['keep']);
      expect(vault.threads, isEmpty);
      expect(vault.actionItems.values, ['keep']);
      expect(vault.mentions.values, ['keep']);
      expect(vault.notifications.values, ['keep']);
      expect(vault.danglingReferences(), isEmpty);
    });

    test('ExpiryPolicy.due and nextDeadline find what the sweeper needs', () {
      final cards = [
        InMemoryVault.newCard('a', now: t0),
        InMemoryVault.newCard('b', now: t0, expiresAt: t0.add(const Duration(hours: 3))),
        InMemoryVault.newCard('c', now: t0, expiresAt: t0.add(const Duration(minutes: 8))),
        InMemoryVault.newCard('d', now: t0, expiresAt: t0.subtract(const Duration(hours: 1))),
        InMemoryVault.newCard('e', now: t0, expiresAt: t0),
      ];
      expect(ExpiryPolicy.nextDeadline(cards, now: t0), t0.add(const Duration(minutes: 8)));
      expect(ExpiryPolicy.due(cards, now: t0).map((c) => c.id), ['d', 'e']);
      expect(ExpiryPolicy.nextDeadline([cards.first], now: t0), isNull);
    });
  });
}

// ----------------------------------------------------------------------- model

/// What the vault should hold, in the simplest possible terms.
final class _Model {
  _Model(this.now);

  DateTime now;
  int serial = 0;

  /// Cards that are alive: `id -> expiresAt` (null = permanent).
  final Map<String, DateTime?> expiry = {};
  final Map<String, bool> pinned = {};
  final Set<String> gone = {};

  List<String> get aliveIds => expiry.keys.toList()..sort();

  /// The cards a sweep at [now] deletes, in the order it deletes them: soonest first.
  List<String> get dueIds =>
      (expiry.entries.where((e) => e.value != null && !e.value!.isAfter(now)).toList()
            ..sort((a, b) {
              final byTime = a.value!.compareTo(b.value!);
              return byTime != 0 ? byTime : a.key.compareTo(b.key);
            }))
          .map((e) => e.key)
          .toList();

  void remove(String id) {
    expiry.remove(id);
    pinned.remove(id);
    gone.add(id);
  }
}

/// The vault under test, its clock, and the model it is compared with. The model is the
/// same object the framework updates, so at the start of every command it describes the
/// state the previous commands left behind.
final class _System {
  _System(this.model) : now = model.now;

  final _Model model;
  final InMemoryVault vault = InMemoryVault();
  DateTime now;
  int serial = 0;

  /// Compares everything the model knows with the vault. Runs at the start of each command
  /// and in the explicit audit command, so every state is checked, not only the last.
  void audit() {
    final m = model;
    expect(vault.cards.keys.toList()..sort(), m.aliveIds, reason: 'the cards that are alive');
    for (final id in m.aliveIds) {
      final card = vault.cards[id]!;
      expect(card.expiresAt, m.expiry[id], reason: 'expiry of $id');
      expect(card.isPinned, m.pinned[id], reason: 'pin of $id');
    }
    for (final id in m.gone) {
      expect(vault.cards, isNot(contains(id)), reason: '$id was deleted and stays deleted');
    }
    expect(vault.danglingReferences(), isEmpty, reason: 'no dependents of a deleted card');
    final seen = <String>{};
    for (final d in vault.deletions) {
      expect(seen.add(d.id), isTrue, reason: '${d.id} was deleted more than once');
      expect(d.expiresAt, isNotNull, reason: '${d.id} was permanent but was deleted');
      expect(d.expiresAt!.isAfter(d.at), isFalse, reason: '${d.id} was deleted before it expired');
    }
    for (final entry in m.expiry.entries.where((e) => e.value == null)) {
      expect(vault.cards, contains(entry.key), reason: 'permanent ${entry.key} is still here');
    }
    expect(now, m.now, reason: 'the vault and the model agree on the time');
  }

  /// Audits the state first, then runs [body].
  R step<R>(R Function() body) {
    audit();
    return body();
  }
}

/// How a direct delete ended.
enum _Outcome { deleted, absent, permanent, notExpired }

final class _SweeperBehavior extends Behavior<_Model, _System> {
  static final _start = DateTime.utc(2026, 11, 29, 12);

  @override
  _Model initialState() {
    final m = _Model(_start);
    // Three cards so the first commands have something to act on: one permanent, one
    // expiring in 8 minutes (like the Guest Vault's parking note), one in two days.
    m.expiry['seed_a'] = null;
    m.expiry['seed_b'] = _start.add(const Duration(minutes: 8));
    m.expiry['seed_c'] = _start.add(const Duration(days: 2));
    for (final id in m.expiry.keys) {
      m.pinned[id] = false;
    }
    return m;
  }

  @override
  _System createSystem(_Model s) {
    final system = _System(s);
    String? previous;
    for (final entry in s.expiry.entries) {
      system.vault.add(
        InMemoryVault.newCard(entry.key, now: s.now, expiresAt: entry.value),
        linkedTo: previous,
      );
      previous = entry.key;
    }
    return system;
  }

  @override
  void destroySystem(_System system) {}

  @override
  List<Command<_Model, _System>> generateCommands(_Model s) {
    final ids = s.aliveIds;
    final known = [...ids, ...s.gone]..sort();
    // Minutes ahead of the clock: from right now to three days.
    final ahead = integer(min: 0, max: 3 * 24 * 60);

    return [
      Action1<_Model, _System, int?, void>(
        'capture, with an expiry in minutes or none',
        nullable(ahead),
        nextState: (m, minutes) {
          final id = 'c${m.serial++}';
          m.expiry[id] = minutes == null ? null : m.now.add(Duration(minutes: minutes));
          m.pinned[id] = false;
        },
        run: (sys, minutes) => sys.step(() {
          final id = 'c${sys.serial++}';
          final links = sys.vault.cards.keys.toList()..sort();
          sys.vault.add(
            InMemoryVault.newCard(
              id,
              now: sys.now,
              expiresAt: minutes == null ? null : sys.now.add(Duration(minutes: minutes)),
            ),
            linkedTo: links.isEmpty ? null : links.first,
          );
        }),
      ),
      Action1<_Model, _System, int, void>(
        'advance the clock, two days back to three days forward',
        integer(min: -2 * 24 * 60, max: 3 * 24 * 60),
        nextState: (m, minutes) => m.now = m.now.add(Duration(minutes: minutes)),
        run: (sys, minutes) => sys.step(() => sys.now = sys.now.add(Duration(minutes: minutes))),
      ),
      if (ids.isNotEmpty) ...[
        Action2<_Model, _System, String, int, void>(
          'set an expiry',
          constantFrom(ids),
          ahead,
          // Shrinking drops steps, so a command may name a card that is already gone.
          precondition: (m, id, minutes) => m.expiry.containsKey(id),
          nextState: (m, id, minutes) => m.expiry[id] = m.now.add(Duration(minutes: minutes)),
          run: (sys, id, minutes) => sys.step(
            () => sys.vault.update(
              id,
              (c) => c.copyWith(expiresAt: sys.now.add(Duration(minutes: minutes))),
            ),
          ),
        ),
        Action1<_Model, _System, String, void>(
          'clear the expiry (Never)',
          constantFrom(ids),
          precondition: (m, id) => m.expiry.containsKey(id),
          nextState: (m, id) => m.expiry[id] = null,
          run: (sys, id) =>
              sys.step(() => sys.vault.update(id, (c) => c.copyWith(expiresAt: null))),
        ),
        Action2<_Model, _System, String, bool, void>(
          'pin or unpin',
          constantFrom(ids),
          boolean(),
          precondition: (m, id, pin) => m.expiry.containsKey(id),
          nextState: (m, id, pin) => m.pinned[id] = pin,
          run: (sys, id, pin) =>
              sys.step(() => sys.vault.update(id, (c) => c.copyWith(isPinned: pin))),
        ),
        Action2<_Model, _System, String, String, void>(
          'edit the headline',
          constantFrom(ids),
          string(maxLength: 12),
          precondition: (m, id, text) => m.expiry.containsKey(id),
          nextState: (m, id, text) {},
          run: (sys, id, text) =>
              sys.step(() => sys.vault.update(id, (c) => c.copyWith(headline: text))),
        ),
      ],
      Action0<_Model, _System, List<String>>(
        'sweep',
        nextState: (m) => m.dueIds.forEach(m.remove),
        run: (sys) => sys.step(() => sys.vault.sweep(sys.now)),
        postcondition: (m, deleted) {
          expect(deleted, m.dueIds, reason: 'exactly the cards due at ${m.now}, soonest first');
          return true;
        },
      ),
      Action0<_Model, _System, (List<String>, List<String>)>(
        'sweep twice',
        nextState: (m) => m.dueIds.forEach(m.remove),
        run: (sys) => sys.step(() => (sys.vault.sweep(sys.now), sys.vault.sweep(sys.now))),
        postcondition: (m, both) {
          expect(both.$1, m.dueIds);
          expect(both.$2, isEmpty, reason: 'the second sweep is a no-op (idempotent)');
          return true;
        },
      ),
      if (known.isNotEmpty)
        Action1<_Model, _System, String, _Outcome>(
          'delete one card directly',
          constantFrom(known),
          nextState: (m, id) {
            if (m.dueIds.contains(id)) m.remove(id);
          },
          run: (sys, id) => sys.step(() {
            try {
              return sys.vault.deleteExpiredCard(id, sys.now) ? _Outcome.deleted : _Outcome.absent;
            } on PermanentDeletion {
              return _Outcome.permanent;
            } on NotYetExpired {
              return _Outcome.notExpired;
            }
          }),
          postcondition: (m, id, outcome) {
            final expected = !m.expiry.containsKey(id)
                ? _Outcome.absent
                : m.expiry[id] == null
                ? _Outcome.permanent
                : m.dueIds.contains(id)
                ? _Outcome.deleted
                : _Outcome.notExpired;
            expect(outcome, expected, reason: 'direct delete of $id at ${m.now}');
            return true;
          },
        ),
      Action0<_Model, _System, void>(
        'audit the whole vault against the model',
        nextState: (m) {},
        run: (sys) => sys.audit(),
      ),
    ];
  }
}
