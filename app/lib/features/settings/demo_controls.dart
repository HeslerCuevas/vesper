import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/sections.dart';
import '../../data/cards/capture_draft.dart';
import '../../data/notifications/notification_scheduler.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_providers.dart';
import '../expiry/expiry_providers.dart';
import '../notifications/notification_providers.dart';
import '../serendipity/serendipity_providers.dart';
import 'settings_action_row.dart';

/// What a demo trigger did, in a sentence for the panel.
typedef DemoOutcome = ({bool ok, String message});

/// The four Séance Demo Controls (spec 05, Requirement 8). Each one runs the real code path of
/// the feature it shows: the notification scheduler, the card repository with the real expiry
/// sweeper and Ash Dissolve, the Serendipity picker and the Memory Echo builder. None of them
/// draws a mock.
class DemoActions {
  DemoActions(this._ref);

  final Ref _ref;

  /// How long the demo note lives.
  static const Duration noteLifetime = Duration(seconds: 60);

  /// The text of the demo note.
  static const String noteText = 'Temporary demo note: self-destructs in 60 seconds';

  /// "Send a memory-attached notification now": the alert the soonest dated task would
  /// make (the seeded concert flyer's, in the Guest Vault), sent at once through the
  /// scheduler.
  Future<DemoOutcome> sendNotification() async {
    final now = clock.now();
    final items = await _ref.read(actionItemRepositoryProvider).watchAll().first;
    final cards = await _ref.read(cardRepositoryProvider).watchAll().first;
    final sample = NotificationScheduler.sampleFor(items: items, cards: cards, now: now);
    if (sample == null) return (ok: false, message: 'Save a memory first, then try again.');
    await _ref.read(notificationSchedulerProvider).fireNow(sample, now: now);
    return (ok: true, message: 'Sent: ${sample.title}. Look at the bell.');
  }

  /// "Create a note that expires in 60 seconds": a real capture with `expiresAt = now + 60 s`.
  /// The real sweeper dissolves it with the Ash Dissolve, so the Stream is shown next.
  Future<DemoOutcome> createExpiringNote() async {
    final now = clock.now();
    await _ref
        .read(cardRepositoryProvider)
        .insertCapture(
          const CaptureDraft(text: noteText),
          now: now,
          expiresAt: now.add(noteLifetime),
        );
    // Aim the sweeper at the new expiry (it also notices the change itself).
    unawaited(_ref.read(expirySweeperProvider).reschedule());
    _ref.read(routerProvider).go(VesperSections.stream.path);
    return (ok: true, message: 'Created. Watch it turn to ash in the Stream in a minute.');
  }

  /// "Run Serendipity Shuffle": draws another pairing for the bottle on the Astral Sea.
  Future<DemoOutcome> runSerendipity() async {
    final drawn = await _ref.read(serendipityProvider.notifier).shuffleAgain();
    return drawn
        ? (
            ok: true,
            message: 'Shuffled. Serendipity on the Constellations screen holds a new pairing.',
          )
        : (ok: false, message: 'No other pair qualifies yet. Old and new memories make pairs.');
  }

  /// "Trigger Memory Echo": the real builder, without its three-day wait.
  Future<DemoOutcome> triggerEcho() async {
    final event = await _ref.read(echoBuilderProvider).forceRun();
    return event == null
        ? (ok: false, message: 'An echo needs three memories on one topic.')
        : (ok: true, message: 'Echo sent to the bell: ${event.title}.');
  }
}

final demoActionsProvider = Provider<DemoActions>(DemoActions.new);

/// The "Séance Demo Controls" panel in Settings: four buttons for a judge with five minutes.
class DemoControlsPanel extends ConsumerStatefulWidget {
  const DemoControlsPanel({super.key});

  @override
  ConsumerState<DemoControlsPanel> createState() => _DemoControlsPanelState();
}

class _DemoControlsPanelState extends ConsumerState<DemoControlsPanel> {
  final _outcome = <String, DemoOutcome>{};
  final _busy = <String>{};

  Future<void> _run(String id, Future<DemoOutcome> Function(DemoActions actions) action) async {
    if (!_busy.add(id)) return;
    setState(() {});
    DemoOutcome result;
    try {
      result = await action(ref.read(demoActionsProvider));
    } on Object {
      result = (ok: false, message: 'That did not work. Try again.');
    }
    if (!mounted) return;
    setState(() {
      _busy.remove(id);
      _outcome[id] = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    Widget row(
      String id,
      String title,
      String button,
      String help,
      Future<DemoOutcome> Function(DemoActions) run,
    ) {
      final outcome = _outcome[id];
      return SettingsActionRow(
        title: title,
        description: help,
        button: button,
        buttonSemanticLabel: title,
        onPressed: _busy.contains(id) ? null : () => _run(id, run),
        message: outcome?.message,
        messageIsGood: outcome?.ok ?? true,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text('S\u00e9ance Demo Controls', style: type.label)),
              const SizedBox(height: VesperMetrics.s1),
              Text(
                'See the real thing now, without waiting for a deadline or a week to pass.',
                style: type.caption,
              ),
            ],
          ),
        ),
        const Divider(),
        row(
          'notify',
          'Send a memory-attached notification now',
          'Send now',
          'The alert a deadline would send, with the memory it came from.',
          (a) => a.sendNotification(),
        ),
        const Divider(),
        row(
          'expire',
          'Create a note that expires in 60 seconds',
          'Create note',
          'A real note that the expiry sweeper dissolves into ash.',
          (a) => a.createExpiringNote(),
        ),
        const Divider(),
        row(
          'serendipity',
          'Run Serendipity Shuffle',
          'Run',
          'Pairs an old memory with a new one.',
          (a) => a.runSerendipity(),
        ),
        const Divider(),
        row(
          'echo',
          'Trigger Memory Echo',
          'Trigger',
          'Gathers memories on one topic that you have not opened.',
          (a) => a.triggerEcho(),
        ),
      ],
    );
  }
}
