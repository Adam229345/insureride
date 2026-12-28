import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

/// Phone notifications before each policy expires.
class Reminders {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _daysBefore = [30, 14, 7, 1];
  static bool _ready = false;

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  /// Clears old reminders and schedules fresh ones at 9 am local time.
  static Future<void> reschedule(List<(Policy, Vehicle)> items) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      var id = 0;
      for (final (policy, vehicle) in items) {
        for (final days in _daysBefore) {
          final e = policy.end;
          final at = DateTime(e.year, e.month, e.day - days, 9);
          if (!at.isAfter(DateTime.now())) continue;
          await _plugin.zonedSchedule(
            id++,
            'Insurance renewal reminder',
            '${vehicle.plate}: policy expires on ${formatDate(e)}',
            tz.TZDateTime.from(at, tz.UTC),
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'renewals',
                'Renewal reminders',
                importance: Importance.high,
                priority: Priority.high,
              ),
              iOS: DarwinNotificationDetails(),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          );
        }
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }
}
