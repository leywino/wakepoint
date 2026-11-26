import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/providers/location/geofence_repository.dart';
import 'package:wakepoint/services/geofence_service.dart';
import 'package:wakepoint/utils/exceptions.dart';

class FakeGeofenceService extends GeofenceService {
  bool throwMissingPlugin = false;
  bool throwPlatformException = false;
  bool fullScreenIntentAllowed = true;
  Map<String, dynamic>? registeredArgs;
  bool removed = false;
  bool settingsOpened = false;
  Future<void> Function(Map<String, dynamic>)? handler;

  @override
  void setEventHandler(Future<void> Function(Map<String, dynamic>)? handler) {
    this.handler = handler;
  }

  @override
  Future<void> register({
    required String tripId,
    required String name,
    required double latitude,
    required double longitude,
    required double arrivalRadiusMeters,
    required double approachRadiusMeters,
  }) async {
    if (throwMissingPlugin) throw MissingPluginException();
    if (throwPlatformException) {
      throw PlatformException(code: 'PLATFORM');
    }
    registeredArgs = {
      'tripId': tripId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'arrivalRadiusMeters': arrivalRadiusMeters,
      'approachRadiusMeters': approachRadiusMeters,
    };
  }

  @override
  Future<void> remove() async {
    if (throwMissingPlugin) throw MissingPluginException();
    if (throwPlatformException) {
      throw PlatformException(code: 'PLATFORM');
    }
    removed = true;
  }

  @override
  Future<bool> canUseFullScreenIntent() async {
    if (throwMissingPlugin) throw MissingPluginException();
    if (throwPlatformException) {
      throw PlatformException(code: 'PLATFORM');
    }
    return fullScreenIntentAllowed;
  }

  @override
  Future<void> openAlarmPresentationSettings() async {
    if (throwMissingPlugin) throw MissingPluginException();
    if (throwPlatformException) {
      throw PlatformException(code: 'PLATFORM');
    }
    settingsOpened = true;
  }

  @override
  Future<Map<String, dynamic>?> consumePendingEvent() async {
    if (throwMissingPlugin) throw MissingPluginException();
    return null;
  }
}

void main() {
  late FakeGeofenceService service;
  late MethodChannelGeofenceRepository repository;

  setUp(() {
    service = FakeGeofenceService();
    repository = MethodChannelGeofenceRepository(service);
  });

  test('setEventHandler forwards the handler and supports cleanup', () {
    Future<void> handler(Map<String, dynamic> event) async {}

    repository.setEventHandler(handler);
    expect(service.handler, same(handler));

    repository.setEventHandler(null);
    expect(service.handler, isNull);
  });

  test('register forwards all trip details', () async {
    await repository.register(
      tripId: 'trip-1',
      name: 'Home',
      latitude: 1,
      longitude: 2,
      arrivalRadiusMeters: 150,
      approachRadiusMeters: 5150,
    );

    expect(service.registeredArgs, {
      'tripId': 'trip-1',
      'name': 'Home',
      'latitude': 1.0,
      'longitude': 2.0,
      'arrivalRadiusMeters': 150.0,
      'approachRadiusMeters': 5150.0,
    });
  });

  test(
    'register maps platform failures to GeofenceRegistrationException',
    () async {
      service.throwPlatformException = true;

      expect(
        () => repository.register(
          tripId: 'trip-1',
          name: 'Home',
          latitude: 1,
          longitude: 2,
          arrivalRadiusMeters: 150,
          approachRadiusMeters: 0,
        ),
        throwsA(isA<GeofenceRegistrationException>()),
      );
    },
  );

  test('register reports iOS-style missing plugin clearly', () async {
    service.throwMissingPlugin = true;

    expect(
      () => repository.register(
        tripId: 'trip-1',
        name: 'Home',
        latitude: 1,
        longitude: 2,
        arrivalRadiusMeters: 150,
        approachRadiusMeters: 0,
      ),
      throwsA(
        isA<GeofenceRegistrationException>().having(
          (error) => error.message,
          'message',
          contains('not available on this platform'),
        ),
      ),
    );
  });

  test('remove maps failures to GeofenceRegistrationException', () async {
    service.throwPlatformException = true;

    expect(
      () => repository.remove(),
      throwsA(isA<GeofenceRegistrationException>()),
    );
  });

  test('remove delegates when supported', () async {
    await repository.remove();

    expect(service.removed, isTrue);
  });

  test(
    'canUseFullScreenIntent returns true when the platform is missing',
    () async {
      service.throwMissingPlugin = true;

      expect(await repository.canUseFullScreenIntent(), isTrue);
    },
  );

  test('canUseFullScreenIntent returns true on platform errors', () async {
    service.throwPlatformException = true;

    expect(await repository.canUseFullScreenIntent(), isTrue);
  });

  test('openAlarmPresentationSettings maps errors', () async {
    service.throwPlatformException = true;

    expect(
      () => repository.openAlarmPresentationSettings(),
      throwsA(isA<GeofenceRegistrationException>()),
    );
  });

  test(
    'openAlarmPresentationSettings is a no-op without native support',
    () async {
      service.throwMissingPlugin = true;

      await repository.openAlarmPresentationSettings();

      expect(service.settingsOpened, isFalse);
    },
  );

  test('consumePendingEvent returns null without native support', () async {
    service.throwMissingPlugin = true;

    expect(await repository.consumePendingEvent(), isNull);
  });
}
