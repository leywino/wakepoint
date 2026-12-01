import 'package:fluttertoast/fluttertoast.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/utils/logger.dart';

/// Central place for reporting failures to the log and translating them into
/// copy that is safe to show to a user.
class ErrorHandler {
  const ErrorHandler._();

  static void report(
    Object error, {
    StackTrace? stackTrace,
    String tag = 'Error',
  }) {
    if (error is WakePointException && error.stackTrace != null) {
      log('$error', tag: tag);
      log(error.stackTrace.toString(), tag: tag);
      return;
    }
    log('$error', tag: tag);
    if (stackTrace != null) log(stackTrace.toString(), tag: tag);
  }

  static void reportAndNotify(
    Object error, {
    StackTrace? stackTrace,
    String tag = 'Error',
  }) {
    report(error, stackTrace: stackTrace, tag: tag);
    Fluttertoast.showToast(msg: userMessage(error));
  }

  static String userMessage(Object error) {
    if (error is LocationPermissionException) {
      return 'Allow location access so WakePoint can monitor your trip.';
    }
    if (error is LocationUnavailableException) {
      return 'Could not read your current location. Try again in a moment.';
    }
    if (error is GeofenceRegistrationException) {
      return 'Could not start destination monitoring. Please try again.';
    }
    if (error is NotificationPermissionException) {
      return 'Notifications are off, so the alarm cannot reach you. '
          'Turn them on and start the trip again.';
    }
    if (error is NotificationException) {
      return 'Notifications are unavailable. Check your permission settings.';
    }
    if (error is StorageException) {
      return 'Could not save your changes. Please try again.';
    }
    if (error is AlarmException) {
      return 'The alarm could not play. Please check your sound settings.';
    }
    return 'Something went wrong. Please try again.';
  }
}
