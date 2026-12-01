import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:vesper_core/vesper_core.dart';
import 'package:web/web.dart' as web;

import 'system_notifier.dart';

/// Web Notifications through `package:web` (spec 05, Requirement 6.4). They are raised while
/// the page is open; the browser cannot wake a closed page without a service worker.
SystemNotifier createPlatformNotifier() => WebSystemNotifier();

class WebSystemNotifier implements SystemNotifier {
  void Function(String cardId)? _onOpen;

  @override
  String get enableLabel => 'Enable browser alerts';

  static SystemPermission _fromBrowser(String value) => switch (value) {
    'granted' => SystemPermission.granted,
    'denied' => SystemPermission.denied,
    _ => SystemPermission.notAsked,
  };

  @override
  Future<SystemPermission> permission() async {
    // The constructor exists on every browser that has the API at all.
    if (!_supported) return SystemPermission.unsupported;
    return _fromBrowser(web.Notification.permission);
  }

  bool get _supported => web.window.has('Notification');

  @override
  Future<SystemPermission> requestPermission() async {
    if (!_supported) return SystemPermission.unsupported;
    // Called from the press of the bell's button: the browser only shows its prompt for a
    // user gesture.
    final result = await web.Notification.requestPermission().toDart;
    return _fromBrowser(result.toDart);
  }

  @override
  Future<void> show(NotificationEvent event) async {
    if (!mayLeaveApp(event) || !_supported || web.Notification.permission != 'granted') return;
    final notification = web.Notification(
      event.title,
      web.NotificationOptions(body: event.contextLine, tag: event.id),
    );
    notification.onclick = ((web.Event _) {
      // Bring the tab forward, then open the memory the alert is about.
      web.window.focus();
      notification.close();
      _onOpen?.call(event.sourceCardId);
    }).toJS;
  }

  @override
  Future<void> syncScheduled(List<NotificationEvent> upcoming) async {}

  @override
  void setOpenHandler(void Function(String cardId)? handler) => _onOpen = handler;

  @override
  void dispose() => _onOpen = null;
}
