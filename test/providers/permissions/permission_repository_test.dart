import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wakepoint/providers/permissions/permission_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const geolocatorChannel = MethodChannel('flutter.baseflow.com/geolocator');
  const permissionChannel = MethodChannel(
    'flutter.baseflow.com/permissions/methods',
  );

  late int geolocatorCheck;
  late int geolocatorRequest;
  late int permissionStatus;
  late List<MethodCall> permissionCalls;

  setUp(() {
    geolocatorCheck = 3;
    geolocatorRequest = 3;
    permissionStatus = 1;
    permissionCalls = [];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(geolocatorChannel, (call) async {
          if (call.method == 'checkPermission') return geolocatorCheck;
          if (call.method == 'requestPermission') return geolocatorRequest;
          return null;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
          permissionCalls.add(call);
          if (call.method == 'checkPermissionStatus') return permissionStatus;
          if (call.method == 'requestPermissions') {
            final ids = (call.arguments as List).cast<int>();
            return {for (final id in ids) id: permissionStatus};
          }
          if (call.method == 'openAppSettings') return true;
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(geolocatorChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null);
  });

  group('location', () {
    test('checkLocation reads the geolocator status', () async {
      geolocatorCheck = 2;

      expect(
        await PlatformPermissionsRepository().checkLocation(),
        LocationPermission.whileInUse,
      );
    });

    test('requestLocationAlways returns granted when already always', () async {
      geolocatorCheck = 3;

      expect(
        await PlatformPermissionsRepository().requestLocationAlways(),
        PermissionRequestResult.granted,
      );
    });

    test('reports permanently denied without prompting again', () async {
      geolocatorCheck = 1;

      expect(
        await PlatformPermissionsRepository().requestLocationAlways(),
        PermissionRequestResult.permanentlyDenied,
      );
    });

    test('requests background access after while-in-use is granted', () async {
      geolocatorCheck = 0;
      geolocatorRequest = 2;
      permissionStatus = 1;

      expect(
        await PlatformPermissionsRepository().requestLocationAlways(),
        PermissionRequestResult.granted,
      );

      final request = permissionCalls.firstWhere(
        (call) => call.method == 'requestPermissions',
      );
      expect(request.arguments, contains(4)); // Permission.locationAlways
    });

    test(
      'reports permanently denied when background request is denied forever',
      () async {
        geolocatorCheck = 2;
        permissionStatus = 4;

        expect(
          await PlatformPermissionsRepository().requestLocationAlways(),
          PermissionRequestResult.permanentlyDenied,
        );
      },
    );

    test('reports denied when the user declines permission', () async {
      geolocatorCheck = 0;
      geolocatorRequest = 0;

      expect(
        await PlatformPermissionsRepository().requestLocationAlways(),
        PermissionRequestResult.denied,
      );
    });
  });

  group('notification, battery and overlay', () {
    test('check methods read permission_handler statuses', () async {
      permissionStatus = 1;
      final repository = PlatformPermissionsRepository();

      expect(await repository.checkNotification(), isTrue);
      expect(await repository.checkBatteryOptimization(), isTrue);
      expect(await repository.checkOverlay(), isTrue);
    });

    test('check methods report false when denied', () async {
      permissionStatus = 0;
      final repository = PlatformPermissionsRepository();

      expect(await repository.checkNotification(), isFalse);
      expect(await repository.checkBatteryOptimization(), isFalse);
      expect(await repository.checkOverlay(), isFalse);
    });

    test('request methods map granted statuses', () async {
      permissionStatus = 1;
      final repository = PlatformPermissionsRepository();

      expect(
        await repository.requestNotification(),
        PermissionRequestResult.granted,
      );
      expect(
        await repository.requestBatteryOptimization(),
        PermissionRequestResult.granted,
      );
      expect(
        await repository.requestOverlay(),
        PermissionRequestResult.granted,
      );
    });

    test('request methods map permanently denied statuses', () async {
      permissionStatus = 4;
      final repository = PlatformPermissionsRepository();

      expect(
        await repository.requestNotification(),
        PermissionRequestResult.permanentlyDenied,
      );
      expect(
        await repository.requestBatteryOptimization(),
        PermissionRequestResult.permanentlyDenied,
      );
      expect(
        await repository.requestOverlay(),
        PermissionRequestResult.permanentlyDenied,
      );
    });

    test('request methods map denied statuses', () async {
      permissionStatus = 0;
      final repository = PlatformPermissionsRepository();

      expect(
        await repository.requestNotification(),
        PermissionRequestResult.denied,
      );
    });

    test('openAppSettingsPage delegates to permission_handler', () async {
      expect(
        await PlatformPermissionsRepository().openAppSettingsPage(),
        isTrue,
      );
      expect(
        permissionCalls.map((call) => call.method),
        contains('openAppSettings'),
      );
    });
  });
}
