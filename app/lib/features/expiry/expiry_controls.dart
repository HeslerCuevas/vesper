import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';
import '../../fx/mist_text.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import '../actions/action_text.dart';
import '../stream/card_view_model.dart';
import '../triage/menu_anchor.dart';
import 'expiry_providers.dart';

/// The expiry choices as popup items: a quiet heading, then `2h`, `24h`, `7d` and `Never`
/// (Requirement 4.2). Shared by the card menu, the drawer and the hover strip.
List<PopupMenuEntry<Object>> expiryMenuItems(BuildContext context, {bool withHeading = true}) {
  final type = VesperTypography.of(context);
  return [
    if (withHeading)
      PopupMenuItem<Object>(
        enabled: false,
        height: 32,
        child: Text('Expires in', style: type.caption),
      ),
    for (final preset in ExpiryPreset.values)
      PopupMenuItem<Object>(
        value: preset,
        height: 40,
        child: Text(preset.label, style: type.body.copyWith(color: VesperColors.textPrimary)),
      ),
  ];
}

/// Opens the expiry presets for [cardId], hanging from [context]'s widget, and applies the
/// one the user picks. Pinning a card never changes its expiry, and `Never` is the only way
/// to clear one (Requirement 4.7).
Future<void> showExpiryMenu(BuildContext context, WidgetRef ref, String cardId) async {
  final position = menuPositionFor(context);
  if (position == null) return;
  // Read before the menu opens: the widget that opened it may be gone when it closes (a
  // card's hover controls vanish as the pointer leaves).
  final actions = ref.read(expiryActionsProvider);
  final picked = await showMenu<Object>(
    context: context,
    position: position,
    items: expiryMenuItems(context),
  );
  if (picked is ExpiryPreset) await actions.apply(cardId, picked);
}

/// The words on an expiry control: how long the card has, or that it never goes.
String expiryControlLabel(DateTime? expiresAt, {required DateTime now}) =>
    expiresAt == null ? 'No expiry' : expiryPhrase(expiresAt, now: now);

/// A small control that says when a card dissolves and opens the presets (`2h`, `24h`,
/// `7d`, `Never`). It lives in the inspection drawer and on a card on hover or focus.
class ExpiryControl extends ConsumerWidget {
  const ExpiryControl({required this.cardId, this.expand = false, super.key});

  final String cardId;

  /// Fill the width given and match a quiet button, for a grid of equal buttons.
  final bool expand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expiresAt = ref.watch(cardViewModelProvider(cardId).select((vm) => vm?.expiresAt));
    final now = ref.watch(nowProvider);
    final label = expiryControlLabel(expiresAt, now: now);
    return Builder(
      builder: (anchor) => ActionControlButton(
        label: label,
        icon: VesperIcons.expiry,
        expand: expand,
        animateLabel: true,
        semanticLabel: 'Change when this memory expires. Now: $label',
        onPressed: () => showExpiryMenu(anchor, ref, cardId),
      ),
    );
  }
}

/// The quiet line of an expiring card: "Expires in 3 hours", and under an hour a live
/// `mm:ss` countdown from [formatCountdown] (`Expires in 09:41`), in `accentText`.
///
/// It refreshes once a second only while less than an hour is left (that is when the
/// seconds matter) and otherwise leaves the refresh to the app clock, so a list of
/// far-off expiries costs nothing.
class ExpiryNote extends ConsumerStatefulWidget {
  const ExpiryNote({required this.expiresAt, required this.prominence, super.key});

  final DateTime expiresAt;
  final double prominence;

  /// Below this the countdown shows seconds and ticks every second.
  static const liveBelow = Duration(hours: 1);

  /// The text for [left]: the phrase above an hour, `Expires in mm:ss` below.
  static String textFor(DateTime expiresAt, {required DateTime now}) {
    final left = expiresAt.difference(now);
    if (left <= Duration.zero || left >= liveBelow) return expiryPhraseOrDone(expiresAt, now: now);
    return 'Expires in ${formatCountdown(left)}';
  }

  /// [expiryPhrase] reads "Expired" once the time has passed, which a card shows for the
  /// moment before the sweeper dissolves it.
  static String expiryPhraseOrDone(DateTime expiresAt, {required DateTime now}) =>
      expiresAt.difference(now) <= Duration.zero
      ? 'Expires in ${formatCountdown(Duration.zero)}'
      : expiryPhrase(expiresAt, now: now);

  @override
  ConsumerState<ExpiryNote> createState() => _ExpiryNoteState();
}

class _ExpiryNoteState extends ConsumerState<ExpiryNote> {
  Timer? _timer;
  bool _live = false;
  late DateTime _now = clock.now();

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(ExpiryNote old) {
    super.didUpdateWidget(old);
    if (old.expiresAt != widget.expiresAt) {
      _now = clock.now();
      _arm();
    }
  }

  /// A one-shot timer until the last hour begins, then one tick per second until it ends.
  void _arm() {
    _timer?.cancel();
    _timer = null;
    final left = widget.expiresAt.difference(clock.now());
    if (left <= Duration.zero) return;
    _live = left <= ExpiryNote.liveBelow;
    _timer = _live
        ? Timer.periodic(const Duration(seconds: 1), (_) => _wake())
        : Timer(left - ExpiryNote.liveBelow, _wake);
  }

  void _wake() {
    if (!mounted) return;
    setState(() => _now = clock.now());
    final left = widget.expiresAt.difference(_now);
    if (left <= Duration.zero) {
      _timer?.cancel();
      _timer = null;
    } else if (!_live && left <= ExpiryNote.liveBelow) {
      _arm();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The app clock refreshes every 30 s; reading it keeps the phrase fresh above an hour.
    final appNow = ref.watch(nowProvider);
    final now = _now.isAfter(appNow) ? _now : appNow;
    final type = VesperTypography.of(context);
    return Text(
      ExpiryNote.textFor(widget.expiresAt, now: now),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: mistedStyle(
        type.caption.copyWith(color: VesperColors.accentText),
        TextRole.accent,
        widget.prominence,
      ),
    );
  }
}
