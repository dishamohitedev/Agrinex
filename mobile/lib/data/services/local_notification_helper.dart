import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationHelper {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (_) {}
  }

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      await init();
      const androidDetails = AndroidNotificationDetails(
        'agrinex_alerts',
        'Agrinex Farm Alerts & Reminders',
        channelDescription:
            'Action reminders and nearby crop disease outbreak alerts',
        importance: Importance.high,
        priority: Priority.high,
      );
      await _plugin.show(
        id,
        title,
        body,
        const NotificationDetails(android: androidDetails),
      );
    } catch (_) {
      // Safe fallback in headless/test environments.
    }
  }
}
