import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final _notifications = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();

    // ✅ Use your actual icon name
    const android = AndroidInitializationSettings('@mipmap/attendlog');
    const settings = InitializationSettings(android: android);
    await _notifications.initialize(settings);

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> scheduleReminder({
    required int id,
    required String subject,
    required DateTime classEndTime,
  }) async {
    final reminderTime = classEndTime.add(const Duration(minutes: 10));
    if (reminderTime.isBefore(DateTime.now())) return;

    await _notifications.zonedSchedule(
      id,
      '📋 Mark Your Attendance!',
      'Did you attend $subject? Tap to mark it now.',
      tz.TZDateTime.from(reminderTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'attendance_channel',
          'Attendance Reminders',
          channelDescription: 'Reminds you to mark attendance after class',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/attendlog',  // ✅ updated here too
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}
