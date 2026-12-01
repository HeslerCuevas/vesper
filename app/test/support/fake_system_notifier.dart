import 'package:vesper/data/notifications/system_notifier.dart';
import 'package:vesper_core/vesper_core.dart';

/// A [SystemNotifier] that records what it was asked, so tests need no browser or phone.
class FakeSystemNotifier implements SystemNotifier {
  FakeSystemNotifier({
    this.current = SystemPermission.notAsked,
    this.answer = SystemPermission.granted,
  });

  /// What [permission] reports.
  SystemPermission current;

  /// What [requestPermission] turns [current] into.
  SystemPermission answer;

  /// How many times the person was asked.
  int requests = 0;

  final shown = <NotificationEvent>[];
  var scheduled = <NotificationEvent>[];
  void Function(String cardId)? opener;

  @override
  String get enableLabel => 'Enable browser alerts';

  @override
  Future<SystemPermission> permission() async => current;

  @override
  Future<SystemPermission> requestPermission() async {
    requests++;
    return current = answer;
  }

  @override
  Future<void> show(NotificationEvent event) async {
    if (!mayLeaveApp(event) || current != SystemPermission.granted) return;
    shown.add(event);
  }

  @override
  Future<void> syncScheduled(List<NotificationEvent> upcoming) async => scheduled = upcoming;

  @override
  void setOpenHandler(void Function(String cardId)? handler) => opener = handler;

  @override
  void dispose() => opener = null;
}
