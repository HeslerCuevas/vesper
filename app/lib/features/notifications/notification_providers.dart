import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/sections.dart';
import '../../data/notifications/echo_builder.dart';
import '../../data/notifications/echo_dedupe.dart';
import '../../data/notifications/notification_repository.dart';
import '../../data/notifications/notification_scheduler.dart';
import '../../data/notifications/system_notifier.dart';
import '../actions/action_providers.dart';
import '../compile/selection_controller.dart';
import '../inspection/inspection_actions.dart';
import '../search/search_controller.dart';

// ---------------------------------------------------------------- services

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(databaseProvider)),
);

/// Alerts outside the app (web notifications, phone local notifications). Tests override it.
final systemNotifierProvider = Provider<SystemNotifier>((ref) {
  final notifier = createSystemNotifier();
  ref.onDispose(notifier.dispose);
  return notifier;
});

final notificationSchedulerProvider = Provider<NotificationScheduler>(
  (ref) => NotificationScheduler(
    repository: ref.watch(notificationRepositoryProvider),
    system: ref.watch(systemNotifierProvider),
    loadItems: () => ref.read(actionItemRepositoryProvider).watchAll().first,
    loadCards: () => ref.read(cardRepositoryProvider).watchAll().first,
  ),
);

final echoBuilderProvider = Provider<EchoBuilder>(
  (ref) => EchoBuilder(
    repository: ref.watch(notificationRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    database: ref.watch(databaseProvider),
    loadCards: () => ref.read(cardRepositoryProvider).watchAll().first,
  ),
);

// ---------------------------------------------------------------- what the bell shows

/// Every stored alert, newest first.
final allNotificationsProvider = StreamProvider<List<NotificationEvent>>(
  (ref) => ref.watch(notificationRepositoryProvider).watchAll(),
);

/// "Now" for alerts: it moves on the app clock's tick and at the exact moment the next alert
/// is due, so an alert appears when its time comes and not up to 30 seconds later.
class NotificationClock extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    ref.listen(nowProvider, (_, now) => state = clock.now());
    ref.listen(allNotificationsProvider, (_, next) => _aim(next.value));
    // The first emission may already be in: aim at it once the provider is built.
    scheduleMicrotask(() {
      if (ref.mounted) _aim(ref.read(allNotificationsProvider).value);
    });
    return clock.now();
  }

  void _aim(List<NotificationEvent>? events) {
    _timer?.cancel();
    if (events == null) return;
    final now = clock.now();
    DateTime? next;
    for (final e in events) {
      if (e.scheduledFor.isAfter(now) && (next == null || e.scheduledFor.isBefore(next))) {
        next = e.scheduledFor;
      }
    }
    if (next == null) return;
    // A timer cannot be longer than the platform allows; the 30 second tick re-aims anyway.
    final wait = next.difference(now) + const Duration(milliseconds: 5);
    _timer = Timer(wait, () {
      if (!ref.mounted) return;
      state = clock.now();
      _aim(ref.read(allNotificationsProvider).value);
    });
  }
}

final notificationClockProvider = NotifierProvider<NotificationClock, DateTime>(
  NotificationClock.new,
);

/// The alerts whose time has come, newest first: what the Notification Center lists.
final sentNotificationsProvider = Provider<List<NotificationEvent>>((ref) {
  final now = ref.watch(notificationClockProvider);
  final all = ref.watch(allNotificationsProvider).value ?? const <NotificationEvent>[];
  // A Memory Echo that repeats an earlier one is shown once.
  return dedupeEchoes([
    for (final e in all)
      if (!e.scheduledFor.isAfter(now)) e,
  ]);
});

/// How many sent alerts are unread: the bell's badge.
final unreadNotificationCountProvider = Provider<int>(
  (ref) => ref.watch(sentNotificationsProvider.select((l) => l.where((e) => !e.read).length)),
);

// ---------------------------------------------------------------- permission

/// Whether alerts may leave the app. Asked for only by [request], from the bell's button.
class SystemPermissionController extends Notifier<SystemPermission> {
  @override
  SystemPermission build() {
    unawaited(_read());
    return SystemPermission.unsupported;
  }

  Future<void> _read() async {
    final value = await ref.read(systemNotifierProvider).permission();
    if (ref.mounted) state = value;
  }

  Future<void> request() async {
    final value = await ref.read(systemNotifierProvider).requestPermission();
    if (ref.mounted) state = value;
    // Alerts already planned can now be handed to the phone's own schedule.
    await ref.read(notificationSchedulerProvider).recompute();
  }
}

final systemPermissionProvider = NotifierProvider<SystemPermissionController, SystemPermission>(
  SystemPermissionController.new,
);

// ---------------------------------------------------------------- the toast

/// The in-app toast of the alert that just came due, or null (spec 05, Requirement 6.1).
class ToastController extends Notifier<NotificationEvent?> {
  /// How long a toast stays.
  static const Duration lifetime = Duration(seconds: 6);

  Timer? _timer;

  @override
  NotificationEvent? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(NotificationEvent event) {
    _timer?.cancel();
    state = event;
    _timer = Timer(lifetime, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    if (ref.mounted) state = null;
  }
}

final toastProvider = NotifierProvider<ToastController, NotificationEvent?>(ToastController.new);

// ---------------------------------------------------------------- opening what an alert is about

/// Taking a person from an alert to its memory, whatever the layout and wherever they are.
class NotificationNavigator {
  NotificationNavigator(this._ref);

  final Ref _ref;

  /// Opens the memory [cardId]: the inspection pane beside the stream on desktop, a sheet on
  /// tablets and the full-screen `/card/:id` route on phones.
  void openCard(String cardId) {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) {
      _ref.read(selectedCardIdProvider.notifier).select(cardId);
      return;
    }
    // The desktop pane lives beside the Stream, so go there first.
    if (Breakpoint.of(context).hasSidebar) {
      _ref.read(routerProvider).go(VesperSections.stream.path);
    }
    _ref.read(inspectionActionsProvider).openById(cardId);
  }

  /// The Memory Echo's "Review": the digest's memories as the results of a search.
  void reviewCards(List<String> ids) {
    _ref.read(searchControllerProvider.notifier).showCards(ids, label: 'Memory Echo');
    _ref.read(routerProvider).go(VesperSections.stream.path);
  }

  /// The Memory Echo's "Compile": picks the digest's memories for Compile and returns to the
  /// Stream, where the selection bar offers the three documents.
  void selectForCompile(List<String> ids) {
    final selection = _ref.read(selectionProvider.notifier)..clear();
    selection.addAll(ids);
    _ref.read(routerProvider).go(VesperSections.stream.path);
  }
}

final notificationNavigatorProvider = Provider<NotificationNavigator>(NotificationNavigator.new);

// ---------------------------------------------------------------- the runtime

/// Runs the alerts while the app is open: plans them on start, on resume, when a task or an
/// expiry changes and when the time zone changes; raises each at its time as a toast and, with
/// permission, as a system alert; and opens the memory when a system alert is tapped. It
/// starts from `main`, so widget tests build the whole app without it.
class NotificationRuntime {
  NotificationRuntime(this._ref);

  final Ref _ref;
  Timer? _debounce;
  Duration? _offset;
  Set<String>? _seen;
  bool _started = false;

  /// How long after a change to wait before planning again, so a burst of edits plans once.
  static const Duration settle = Duration(milliseconds: 400);

  void start() {
    if (_started) return;
    _started = true;
    _offset = clock.now().timeZoneOffset;
    final system = _ref.read(systemNotifierProvider);
    system.setOpenHandler(_ref.read(notificationNavigatorProvider).openCard);

    // Tasks and expiries changed: plan again.
    _ref.listen(allActionItemsProvider, (_, _) => _later());
    _ref.listen(allCardsProvider, (_, _) => _later());

    // Time zone changed while running (travel, a system setting): the words are recomputed.
    _ref.listen(nowProvider, (_, now) {
      final offset = now.timeZoneOffset;
      if (offset != _offset) {
        _offset = offset;
        unawaited(refresh());
      }
    });

    final listener = AppLifecycleListener(onResume: () => unawaited(refresh(echo: true)));
    _ref.onDispose(listener.dispose);
    _ref.onDispose(() => _debounce?.cancel());
    unawaited(_boot());
  }

  Future<void> _boot() async {
    try {
      // The alerts already sent when the app opens are history, not news: note them before
      // listening, so only an alert that comes due from now on raises a toast.
      await _ref.read(allNotificationsProvider.future);
      if (!_ref.mounted) return;
      _seen = {for (final e in _ref.read(sentNotificationsProvider)) e.id};
      _ref.listen(sentNotificationsProvider, (_, sent) => _deliver(sent));
      await refresh(echo: true);
    } on Object {
      // Alerts are a convenience: the next change plans again.
    }
  }

  void _later() {
    _debounce?.cancel();
    _debounce = Timer(settle, () => unawaited(refresh()));
  }

  /// Plans the alerts again now, and (with [echo]) makes a Memory Echo digest when one is due.
  Future<void> refresh({bool echo = false}) async {
    try {
      await _ref.read(notificationSchedulerProvider).recompute();
      if (echo) await _ref.read(echoBuilderProvider).runIfDue();
    } on Object {
      // Alerts are a convenience: a failed plan is retried at the next change.
    }
  }

  void _deliver(List<NotificationEvent> sent) {
    final seen = _seen;
    if (seen == null) return;
    final fresh = [
      for (final e in sent)
        if (!seen.contains(e.id)) e,
    ];
    if (fresh.isEmpty) return;
    seen.addAll(fresh.map((e) => e.id));
    // The newest one is shown; each can still raise its system alert.
    final system = _ref.read(systemNotifierProvider);
    for (final e in fresh.reversed) {
      unawaited(system.show(e));
    }
    _ref.read(toastProvider.notifier).show(fresh.first);
  }
}

final notificationRuntimeProvider = Provider<NotificationRuntime>(NotificationRuntime.new);
