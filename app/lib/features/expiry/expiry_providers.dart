import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/expiry/expiry_sweeper.dart';
import '../../fx/ash_stage.dart';

/// The expiry presets of the card menu, the drawer and the hover strip (Requirement 4.2).
/// `Never` clears the expiry; pinning a card never does (Requirement 4.7).
enum ExpiryPreset {
  twoHours('2h', Duration(hours: 2)),
  day('24h', Duration(hours: 24)),
  week('7d', Duration(days: 7)),
  never('Never', null);

  const ExpiryPreset(this.label, this.after);

  final String label;

  /// How long from now the card lasts, or null for "never".
  final Duration? after;

  /// The `expiresAt` this preset gives a card changed at [now]; null clears it.
  DateTime? at(DateTime now) => after == null ? null : now.add(after!).toUtc();
}

/// Where a visible card dissolves: the Ash Dissolve stage (`fx/ash_stage.dart`).
final dissolveStageProvider = Provider<DissolveStage>((ref) => ref.watch(ashStageProvider));

/// The one sweeper. Nothing sweeps until `main` starts it, so widget tests can build the
/// whole app without cards dissolving under them. After that it also wakes on resume and
/// whenever an expiry changes.
final expirySweeperProvider = Provider<ExpirySweeper>((ref) {
  final sweeper = ExpirySweeper(
    repository: ref.watch(cardRepositoryProvider),
    stage: ref.watch(dissolveStageProvider),
  );
  ref.onDispose(sweeper.dispose);

  // Re-aim the timer whenever the set of expiry times changes: an expiry was set, moved or
  // cleared, a card was captured with one, or a card was deleted.
  var signature = '';
  ref.listen(allCardsProvider, (_, next) {
    final cards = next.value;
    if (cards == null) return;
    final times = [for (final c in cards) c.expiresAt?.microsecondsSinceEpoch].nonNulls.toList()
      ..sort();
    final changed = times.join(',');
    if (changed == signature) return;
    signature = changed;
    unawaited(sweeper.reschedule());
  });
  return sweeper;
});

/// Sweeps again when the app returns to the foreground: the clock may have moved a long way.
final expirySweeperLifecycleProvider = Provider<void>((ref) {
  final sweeper = ref.watch(expirySweeperProvider);
  final listener = AppLifecycleListener(onResume: () => unawaited(sweeper.resume()));
  ref.onDispose(listener.dispose);
});

/// Setting and clearing a card's expiry. The only writers of `expiresAt` besides digestion.
class ExpiryActions {
  ExpiryActions(this._ref);

  final Ref _ref;

  /// Applies [preset] to card [id]. A card set to a past-due moment is not possible through
  /// a preset, so nothing here can delete a card; the sweeper does that, later.
  Future<void> apply(String id, ExpiryPreset preset) async {
    await _ref.read(cardRepositoryProvider).setExpiry(id, preset.at(clock.now()));
    await _ref.read(expirySweeperProvider).reschedule();
  }
}

final expiryActionsProvider = Provider<ExpiryActions>(ExpiryActions.new);
