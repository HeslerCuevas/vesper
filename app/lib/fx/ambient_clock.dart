import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/motion.dart';

/// The one ticker behind every ambient effect (spec 01 Requirement 8.1).
///
/// It only runs while somebody listens and while it is [active]. A card that is crisp,
/// pinned or lit never listens, so a screen without mist costs no frames. It is
/// limited to [maxFps] because mist drifts slowly; 30 updates a second is smooth to
/// the eye and halves the paint work.
class AmbientClock extends ChangeNotifier {
  AmbientClock({required TickerProvider vsync, this.maxFps = 30}) {
    _ticker = vsync.createTicker(_onTick);
  }

  final int maxFps;
  late final Ticker _ticker;

  int _listeners = 0;
  bool _active = true;
  Duration _base = Duration.zero;
  Duration _run = Duration.zero;
  Duration _lastNotify = Duration.zero;

  /// Seconds since the clock started, in ticker time (pauses with the ticker).
  double get seconds => (_base + _run).inMicroseconds / Duration.microsecondsPerSecond;

  bool get isTicking => _ticker.isActive;

  /// Whether the clock may run at all: false while the app is hidden or in the
  /// background, and while motion is reduced.
  bool get active => _active;

  set active(bool value) {
    if (_active == value) return;
    _active = value;
    _sync();
  }

  void _onTick(Duration elapsed) {
    _run = elapsed;
    // Frames rarely land exactly on the interval (16.67 ms frames give 33.33 ms pairs),
    // so accept a gap a little under it instead of dropping to every third frame.
    final minGap = Duration(microseconds: Duration.microsecondsPerSecond * 9 ~/ (10 * maxFps));
    if (elapsed - _lastNotify < minGap) return;
    _lastNotify = elapsed;
    notifyListeners();
  }

  void _sync() {
    final shouldRun = _active && _listeners > 0;
    if (shouldRun && !_ticker.isActive) {
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
      // A restarted ticker counts from zero again; keep `seconds` monotonic.
      _base += _run;
      _run = Duration.zero;
      _lastNotify = Duration.zero;
    }
  }

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _listeners++;
    _sync();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    _listeners = (_listeners - 1).clamp(0, 1 << 30);
    _sync();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// Owns the [AmbientClock] and pauses it when the app is backgrounded or the browser
/// tab is hidden (Flutter reports both as a non-visible lifecycle state), and while
/// motion is reduced.
class AmbientClockScope extends ConsumerStatefulWidget {
  const AmbientClockScope({required this.child, super.key});

  final Widget child;

  /// The shared clock, or `null` when no scope is above [context] (tests, previews).
  static AmbientClock? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_ClockInherited>()?.clock;

  @override
  ConsumerState<AmbientClockScope> createState() => _AmbientClockScopeState();
}

class _AmbientClockScopeState extends ConsumerState<AmbientClockScope>
    with SingleTickerProviderStateMixin {
  late final AmbientClock _clock = AmbientClock(vsync: this);
  late final AppLifecycleListener _lifecycle;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _visible = switch (WidgetsBinding.instance.lifecycleState) {
      null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      _ => false,
    };
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _visible = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
        _apply();
      },
    );
  }

  void _apply() => _clock.active = _visible && !ref.read(motionPolicyProvider).isReduced;

  @override
  void dispose() {
    _lifecycle.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(motionPolicyProvider, (_, policy) => _apply());
    _apply();
    return _ClockInherited(clock: _clock, child: widget.child);
  }
}

class _ClockInherited extends InheritedWidget {
  const _ClockInherited({required this.clock, required super.child});

  final AmbientClock clock;

  @override
  bool updateShouldNotify(_ClockInherited oldWidget) => clock != oldWidget.clock;
}
