import 'package:vesper_core/vesper_core.dart';

import 'system_notifier.dart';

/// No system alerts here (VM tests and desktop builds): everything stays in the app.
SystemNotifier createPlatformNotifier() => _NoSystemNotifier();

class _NoSystemNotifier implements SystemNotifier {
  @override
  String get enableLabel => 'Enable alerts';

  @override
  Future<SystemPermission> permission() async => SystemPermission.unsupported;

  @override
  Future<SystemPermission> requestPermission() async => SystemPermission.unsupported;

  @override
  Future<void> show(NotificationEvent event) async {}

  @override
  Future<void> syncScheduled(List<NotificationEvent> upcoming) async {}

  @override
  void setOpenHandler(void Function(String cardId)? handler) {}

  @override
  void dispose() {}
}
