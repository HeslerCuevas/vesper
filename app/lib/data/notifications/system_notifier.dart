import 'package:vesper_core/vesper_core.dart';

import 'system_notifier_stub.dart'
    if (dart.library.js_interop) 'system_notifier_web.dart'
    if (dart.library.io) 'system_notifier_io.dart'
    as platform;

/// Whether alerts may leave the app (spec 05, Requirement 6.4).
enum SystemPermission {
  /// This platform has no system alerts (the Dart VM in tests, desktop builds).
  unsupported,

  /// Not asked yet. The bell offers the button that asks.
  notAsked,

  granted,

  /// The person said no. The app keeps its own alerts and says so quietly in the bell.
  denied,
}

/// Alerts outside the app: Web Notifications in a browser, zoned local notifications on a
/// phone. The platform code sits behind conditional imports, so the Dart VM tests and the
/// WebAssembly build each compile only their own half.
///
/// Permission is asked for only by [requestPermission], which the bell calls when the person
/// presses "Enable browser alerts" (never on launch).
abstract class SystemNotifier {
  /// The label of the button that asks for permission.
  String get enableLabel;

  Future<SystemPermission> permission();

  /// Asks the platform. Call it from a tap: a browser refuses to ask otherwise.
  Future<SystemPermission> requestPermission();

  /// Raises [event] now (a web notification, or an immediate local one). Does nothing without
  /// permission, and never for an in-app-only event such as the Memory Echo digest.
  Future<void> show(NotificationEvent event);

  /// Makes the platform's own schedule match [upcoming], the alerts yet to come, oldest
  /// first. Mobile schedules them with the OS so they arrive with the app closed; the web
  /// cannot, so it does nothing here and raises them from [show] while the page is open.
  Future<void> syncScheduled(List<NotificationEvent> upcoming);

  /// Called with the source card's id when a person taps an alert of the system. A tap that
  /// opened the app from closed is delivered as soon as a handler is set.
  void setOpenHandler(void Function(String cardId)? handler);

  /// Stops listening.
  void dispose();
}

/// Whether [event] may ever leave the app: the Memory Echo digest stays in the app.
bool mayLeaveApp(NotificationEvent event) => event.type != NotificationType.resurfaceDigest;

/// The notifier of this platform.
SystemNotifier createSystemNotifier() => platform.createPlatformNotifier();
