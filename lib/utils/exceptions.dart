/// Base type for all recoverable WakePoint failures.
class WakePointException implements Exception {
  const WakePointException(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() {
    final buffer = StringBuffer(message);
    if (cause != null) buffer.write(' (cause: $cause)');
    return buffer.toString();
  }
}

class LocationPermissionException extends WakePointException {
  const LocationPermissionException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

class LocationUnavailableException extends WakePointException {
  const LocationUnavailableException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

class GeofenceRegistrationException extends WakePointException {
  const GeofenceRegistrationException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

class NotificationException extends WakePointException {
  const NotificationException(super.message, {super.cause, super.stackTrace});
}

class NotificationPermissionException extends WakePointException {
  const NotificationPermissionException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

class StorageException extends WakePointException {
  const StorageException(super.message, {super.cause, super.stackTrace});
}

class AlarmException extends WakePointException {
  const AlarmException(super.message, {super.cause, super.stackTrace});
}

class PlaceSearchException extends WakePointException {
  const PlaceSearchException(super.message, {super.cause, super.stackTrace});
}

class DataTransferException extends WakePointException {
  const DataTransferException(
    super.message, {
    this.details = const [],
    super.cause,
    super.stackTrace,
  });

  final List<String> details;
}
