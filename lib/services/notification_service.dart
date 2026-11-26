import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'notification_service.g.dart';

const int trackingNotificationId = 1;
const int alarmNotificationId = 0;

/// Testable boundary around local notifications.
abstract class NotificationService {
  Future<void> initialize({required Future<void> Function() onStopTracking});

  Future<void> showTrackingNotification(LocationModel target);

  Future<void> cancelTrackingNotification();

  Future<void> cancelAlarmNotification();
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize({
    required Future<void> Function() onStopTracking,
  }) async {
    if (_initialized) return;
    try {
      const androidSettings = AndroidInitializationSettings(
        'ic_stat_notification',
      );
      const settings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          if (response.actionId == 'STOP_TRACKING') {
            onStopTracking();
          }
        },
      );
      _initialized = true;
    } catch (error, stackTrace) {
      log(
        'Unable to initialize notifications: $error',
        tag: 'NotificationService',
      );
      throw NotificationException(
        'Unable to initialize notifications',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> showTrackingNotification(LocationModel target) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        kNotificationTrackingChannelId,
        'Trip monitoring',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        showWhen: false,
        icon: 'ic_stat_notification',
        onlyAlertOnce: true,
        actions: [
          const AndroidNotificationAction(
            'STOP_TRACKING',
            'Stop trip',
            showsUserInterface: true,
          ),
        ],
      );
      await _plugin.show(
        id: trackingNotificationId,
        title: 'Monitoring ${target.name}',
        body: 'WakePoint will alert you as you approach your destination.',
        notificationDetails: NotificationDetails(android: androidDetails),
      );
    } catch (error, stackTrace) {
      throw NotificationException(
        'Unable to show the trip notification',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> cancelTrackingNotification() async {
    try {
      await _plugin.cancel(id: trackingNotificationId);
    } catch (error, stackTrace) {
      throw NotificationException(
        'Unable to cancel the trip notification',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> cancelAlarmNotification() async {
    try {
      await _plugin.cancel(id: alarmNotificationId);
    } catch (error, stackTrace) {
      throw NotificationException(
        'Unable to cancel the alarm notification',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}

@Riverpod(keepAlive: true)
NotificationService notificationService(Ref ref) {
  return LocalNotificationService();
}
