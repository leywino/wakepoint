import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

part 'notification_service.g.dart';

const int trackingNotificationId = 1;
const int alarmNotificationId = 0;
const int snoozeNotificationId = 2;

/// Notification ids posted by the Android geofence receiver. Cancelling them
/// from Dart is what stops a ringing arrival when the user snoozes or because
/// the trip ended through another path.
const int kGeofenceAlarmNotificationId = 1000;
const int kGeofenceApproachNotificationId = 1002;

const String kAlarmNotificationCategory = 'wakepoint_alarm';
const String kStopTrackingActionId = 'STOP_TRACKING';

/// Testable boundary around local notifications.
abstract class NotificationService {
  Future<void> initialize({
    required Future<void> Function() onStopTracking,
    Future<void> Function()? onAlarmNotificationTap,
  });

  Future<void> showTrackingNotification(LocationModel target);

  Future<void> cancelTrackingNotification();

  Future<void> cancelAlarmNotification();

  /// Removes the native arrival/approach notifications posted by the platform
  /// geofence receiver. No-op on platforms that do not post them.
  Future<void> cancelArrivalNotification();

  /// Schedules a platform notification so snooze works even when the app is
  /// suspended. Returns the time the alert is expected to fire.
  Future<DateTime> scheduleSnooze({
    required LocationModel destination,
    required Duration delay,
  });

  Future<void> cancelSnooze();
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize({
    required Future<void> Function() onStopTracking,
    Future<void> Function()? onAlarmNotificationTap,
  }) async {
    if (_initialized) return;
    try {
      const androidSettings = AndroidInitializationSettings(
        'ic_stat_notification',
      );
      final darwinSettings = DarwinInitializationSettings(
        // Permission prompts are owned by the staged permission flow so we do
        // not ask twice or at an unexpected moment.
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: [
          DarwinNotificationCategory(
            kAlarmNotificationCategory,
            actions: [
              DarwinNotificationAction.plain(
                kStopTrackingActionId,
                'Stop trip',
                options: {DarwinNotificationActionOption.foreground},
              ),
            ],
          ),
        ],
      );
      final settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          if (response.actionId == kStopTrackingActionId) {
            onStopTracking();
          } else {
            onAlarmNotificationTap?.call();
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

  bool get _isApple =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  @override
  Future<void> showTrackingNotification(LocationModel target) async {
    // "Ongoing" notification is an Android concept. On iOS the tracking
    // notification would be just another alert, so keep iOS quiet until the
    // actually useful arrival/snooze notification.
    if (_isApple) return;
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
            kStopTrackingActionId,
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
      await cancelSnooze();
    } catch (error, stackTrace) {
      throw NotificationException(
        'Unable to cancel the alarm notification',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> cancelArrivalNotification() async {
    if (_isApple) return;
    try {
      await _plugin.cancel(id: kGeofenceAlarmNotificationId);
      await _plugin.cancel(id: kGeofenceApproachNotificationId);
    } catch (error, stackTrace) {
      throw NotificationException(
        'Unable to clear the arrival notification',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<DateTime> scheduleSnooze({
    required LocationModel destination,
    required Duration delay,
  }) async {
    try {
      final now = tz.TZDateTime.now(tz.local);
      final scheduled = now.add(delay);
      final androidDetails = AndroidNotificationDetails(
        kNotificationAlarmChannelId,
        'Wake-up alarm',
        channelDescription: 'WakePoint destination alarms',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        icon: 'ic_stat_notification',
        playSound: true,
        enableVibration: true,
        fullScreenIntent: true,
        autoCancel: false,
        ongoing: true,
        actions: [
          const AndroidNotificationAction(
            kStopTrackingActionId,
            'Stop trip',
            showsUserInterface: true,
          ),
        ],
      );
      final details = NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
          categoryIdentifier: kAlarmNotificationCategory,
        ),
      );
      var exact = false;
      if (!_isApple) {
        try {
          exact =
              await _plugin
                  .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin
                  >()
                  ?.canScheduleExactNotifications() ??
              false;
        } catch (error) {
          log(
            'Unable to query exact alarm access: $error',
            tag: 'NotificationService',
          );
        }
      }
      await _plugin.zonedSchedule(
        id: snoozeNotificationId,
        title: 'Wake up soon',
        body: 'You are nearing ${destination.name}.',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'snooze:${destination.stableId}',
      );
      return scheduled;
    } catch (error, stackTrace) {
      throw NotificationException(
        'Unable to schedule the snoozed alarm',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> cancelSnooze() async {
    try {
      await _plugin.cancel(id: snoozeNotificationId);
    } catch (error, stackTrace) {
      log(
        'Unable to cancel the snoozed alarm: $error',
        tag: 'NotificationService',
      );
      throw NotificationException(
        'Unable to cancel the snoozed alarm',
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
