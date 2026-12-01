import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:vesper_core/vesper_core.dart';

import 'system_notifier.dart';

/// Local notifications on Android and iOS (spec 05, Requirement 6.4): zoned schedules the OS
/// delivers with the app closed, and a tap that opens the source card. On any other
/// platform (desktop builds, the Dart VM in tests) it does nothing and says it is
/// unsupported.
SystemNotifier createPlatformNotifier() =>
    Platform.isAndroid || Platform.isIOS ? PhoneSystemNotifier() : _Unsupported();

class _Unsupported implements SystemNotifier {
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

class PhoneSystemNotifier implements SystemNotifier {
  PhoneSystemNotifier({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// iOS keeps at most 64 pending local notifications.
  static const int maxScheduled = 60;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'vesper_memory_alerts',
      'Memory alerts',
      channelDescription: 'Deadlines and expiring memories',
    ),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  void Function(String cardId)? _onOpen;
  String? _launchCardId;
  bool _ready = false;

  @override
  String get enableLabel => 'Enable alerts';

  Future<void> _ensureReady() async {
    if (_ready) return;
    _ready = true;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked for from the bell, never at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => _opened(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _opened(launch!.notificationResponse?.payload);
    }
  }

  void _opened(String? cardId) {
    if (cardId == null || cardId.isEmpty) return;
    final handler = _onOpen;
    if (handler == null) {
      _launchCardId = cardId;
    } else {
      handler(cardId);
    }
  }

  @override
  Future<SystemPermission> permission() async {
    await _ensureReady();
    final bool? on;
    if (Platform.isAndroid) {
      on = await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.areNotificationsEnabled();
    } else {
      on =
          (await _plugin
                  .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
                  ?.checkPermissions())
              ?.isEnabled;
    }
    // Neither OS says "never asked" apart from "refused", so a closed door reads as not asked.
    return (on ?? false) ? SystemPermission.granted : SystemPermission.notAsked;
  }

  @override
  Future<SystemPermission> requestPermission() async {
    await _ensureReady();
    final bool? granted;
    if (Platform.isAndroid) {
      granted = await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } else {
      granted = await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true);
    }
    return (granted ?? false) ? SystemPermission.granted : SystemPermission.denied;
  }

  /// A stable positive 31-bit id for an event id (the plugin takes an int).
  static int notificationId(String eventId) {
    var h = 0x811c9dc5;
    for (final unit in eventId.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return h;
  }

  @override
  Future<void> show(NotificationEvent event) async {
    if (!mayLeaveApp(event)) return;
    await _ensureReady();
    if (await permission() != SystemPermission.granted) return;
    await _plugin.show(
      id: notificationId(event.id),
      title: event.title,
      body: event.contextLine,
      notificationDetails: _details,
      payload: event.sourceCardId,
    );
  }

  @override
  Future<void> syncScheduled(List<NotificationEvent> upcoming) async {
    await _ensureReady();
    if (await permission() != SystemPermission.granted) return;
    await _plugin.cancelAllPendingNotifications();
    for (final event in upcoming.where(mayLeaveApp).take(maxScheduled)) {
      await _plugin.zonedSchedule(
        id: notificationId(event.id),
        // An absolute instant: UTC names it exactly, whatever zone the phone is in.
        scheduledDate: tz.TZDateTime.from(event.scheduledFor, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: event.title,
        body: event.contextLine,
        payload: event.sourceCardId,
      );
    }
  }

  @override
  void setOpenHandler(void Function(String cardId)? handler) {
    _onOpen = handler;
    final waiting = _launchCardId;
    if (handler != null && waiting != null) {
      _launchCardId = null;
      handler(waiting);
    }
  }

  @override
  void dispose() => _onOpen = null;
}
