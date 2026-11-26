import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wakepoint/services/location_service.dart';
import 'package:wakepoint/utils/exceptions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter.baseflow.com/geolocator');
  late List<MethodCall> calls;

  void mockGeolocator(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return handler(call);
        });
  }

  setUp(() {
    calls = [];
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('calculateDistance', () {
    test('returns zero for identical points', () {
      final service = LocationService();
      expect(service.calculateDistance(48.85, 2.35, 48.85, 2.35), 0);
    });

    test('returns approximately 111 km per degree of latitude', () {
      final service = LocationService();
      final distance = service.calculateDistance(0, 0, 0, 1);
      expect(distance, closeTo(111195, 200));
    });
  });

  group('formatDistance', () {
    test('formats metres below a kilometre', () async {
      final service = LocationService();
      expect(await service.formatDistance(distance: 150), '150 m');
      expect(await service.formatDistance(distance: 999), '999 m');
    });

    test('formats kilometres with one decimal', () async {
      final service = LocationService();
      expect(await service.formatDistance(distance: 1500), '1.5 km');
    });
  });

  group('permissions', () {
    test(
      'checkPermissions returns true when location is always allowed',
      () async {
        mockGeolocator((call) async => 3);
        final service = LocationService();

        expect(await service.checkPermissions(), isTrue);
      },
    );

    test(
      'checkPermissions requests permission when initially denied',
      () async {
        mockGeolocator((call) async {
          if (call.method == 'checkPermission') return 0;
          if (call.method == 'requestPermission') return 2;
          return null;
        });
        final service = LocationService();

        expect(await service.checkPermissions(), isTrue);
      },
    );

    test(
      'checkPermissions returns false for permanently denied access',
      () async {
        mockGeolocator((call) async => 1);
        final service = LocationService();

        expect(await service.checkPermissions(), isFalse);
      },
    );

    test('ensureBackgroundPermission is true when always is granted', () async {
      mockGeolocator((call) async => 3);
      final service = LocationService();

      expect(await service.ensureBackgroundPermission(), isTrue);
    });

    test(
      'ensureBackgroundPermission is false when permanently denied',
      () async {
        mockGeolocator((call) async => 1);
        final service = LocationService();

        expect(await service.ensureBackgroundPermission(), isFalse);
      },
    );
  });

  group('getCurrentPosition', () {
    test('parses the platform position', () async {
      mockGeolocator((call) async {
        if (call.method == 'getCurrentPosition') {
          return <String, dynamic>{
            'latitude': 51.5,
            'longitude': -0.12,
            'timestamp': 1700000000000,
            'accuracy': 4.0,
            'altitude': 10.0,
            'altitudeAccuracy': 1.0,
            'heading': 0.0,
            'headingAccuracy': 0.0,
            'speed': 0.0,
            'speedAccuracy': 0.0,
          };
        }
        return null;
      });
      final service = LocationService();

      final position = await service.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      expect(position.latitude, 51.5);
      expect(position.longitude, -0.12);
      expect(service.currentPosition, position);
    });

    test('wraps platform failures in LocationUnavailableException', () async {
      mockGeolocator((call) async {
        throw PlatformException(code: 'UNAVAILABLE');
      });
      final service = LocationService();

      expect(
        () => service.getCurrentPosition(),
        throwsA(isA<LocationUnavailableException>()),
      );
    });
  });
}
