import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/services/alarm_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const toneChannel = MethodChannel(kMethodChannelTone);
  const vibrationChannel = MethodChannel('vibration');

  late List<MethodCall> toneCalls;
  late List<MethodCall> vibrationCalls;
  late bool failTone;

  setUp(() {
    toneCalls = [];
    vibrationCalls = [];
    failTone = false;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toneChannel, (call) async {
          toneCalls.add(call);
          if (failTone) {
            throw PlatformException(code: 'TONE_FAILED');
          }
          return null;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(vibrationChannel, (call) async {
          vibrationCalls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toneChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(vibrationChannel, null);
  });

  test('plays the selected tone and stops it', () async {
    final service = AlarmService();

    await service.startAlarm(
      enableVibration: false,
      durationSeconds: 0,
      alarmSoundType: AlarmSoundType.alarm,
    );
    service.stopAlarm();

    expect(
      toneCalls.map((call) => call.method),
      containsAll(['playTone', 'stopTone']),
    );
    expect(toneCalls.first.arguments, containsPair('type', 'alarm'));
    expect(
      vibrationCalls.map((call) => call.method),
      isNot(contains('vibrate')),
    );
  });

  test('uses the configured vibration pattern', () async {
    final service = AlarmService(
      defaultVibrationPattern: const [0, 500, 200],
      defaultVibrationIntensities: const [255, 100, 0],
    );

    await service.startAlarm(
      enableVibration: true,
      durationSeconds: 0,
      alarmSoundType: AlarmSoundType.ringtone,
      vibrationPattern: const [0, 300],
      vibrationIntensities: const [200, 0],
    );
    service.stopAlarm();

    final vibrate = vibrationCalls.firstWhere(
      (call) => call.method == 'vibrate',
    );
    expect((vibrate.arguments as Map)['pattern'], const [0, 300]);
    expect((vibrate.arguments as Map)['intensities'], const [200, 0]);
    expect(vibrationCalls.map((call) => call.method), contains('cancel'));
  });

  test('falls back to vibration and logs when tone playback fails', () async {
    failTone = true;
    final service = AlarmService();

    await service.startAlarm(
      enableVibration: false,
      durationSeconds: 0,
      alarmSoundType: AlarmSoundType.ringtone,
    );

    expect(vibrationCalls.map((call) => call.method), contains('vibrate'));

    service.stopAlarm();
  });
}
