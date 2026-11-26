import 'dart:async';

import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/logger.dart';

const List<int> kDefaultVibrationPattern = [0, 2000, 1000, 2000, 1000, 2000];
const List<int> kDefaultVibrationIntensities = [255, 255, 0, 255, 0, 255];

class AlarmService {
  AlarmService({
    this.defaultVibrationPattern = kDefaultVibrationPattern,
    this.defaultVibrationIntensities = kDefaultVibrationIntensities,
  });

  final List<int> defaultVibrationPattern;
  final List<int> defaultVibrationIntensities;

  bool _isVibrating = false;
  Timer? _vibrationTimer;
  Timer? _durationTimer;

  Future<void> startAlarm({
    required bool enableVibration,
    required int durationSeconds,
    required AlarmSoundType alarmSoundType,
    List<int>? vibrationPattern,
    List<int>? vibrationIntensities,
    Function? onAlarmEnd,
  }) async {
    if (enableVibration) {
      _startVibrationPattern(
        vibrationPattern ?? defaultVibrationPattern,
        vibrationIntensities ?? defaultVibrationIntensities,
      );
    }

    if (durationSeconds > 0) {
      _durationTimer?.cancel();
      _durationTimer = Timer(Duration(seconds: durationSeconds), () {
        stopAlarm();
        onAlarmEnd?.call();
      });
    }

    try {
      await _playTone(alarmSoundType);
    } catch (error, stackTrace) {
      // Fall back to vibration so the user still gets an alert, and surface
      // the playback failure in the logs instead of swallowing it.
      ErrorHandler.report(error, stackTrace: stackTrace, tag: 'AlarmService');
      if (!enableVibration) {
        _startVibrationPattern(
          vibrationPattern ?? defaultVibrationPattern,
          vibrationIntensities ?? defaultVibrationIntensities,
        );
      }
    }
  }

  void stopAlarm() {
    _isVibrating = false;
    _vibrationTimer?.cancel();
    _durationTimer?.cancel();
    _vibrationTimer = null;
    _durationTimer = null;
    Vibration.cancel();
    _stopTone();
  }

  void _startVibrationPattern(List<int> pattern, List<int> intensities) {
    _isVibrating = true;
    _vibrationTimer?.cancel();

    void loop() {
      if (!_isVibrating) return;
      Vibration.vibrate(pattern: pattern, intensities: intensities).catchError((
        Object error,
      ) {
        log('Unable to vibrate: $error', tag: 'AlarmService');
      });
      final patternDuration =
          pattern.fold<int>(0, (sum, part) => sum + part) + 1000;
      _vibrationTimer = Timer(Duration(milliseconds: patternDuration), loop);
    }

    loop();
  }

  Future<void> _playTone(AlarmSoundType alarmSoundType) async {
    const platform = MethodChannel(kMethodChannelTone);
    await platform.invokeMethod('playTone', {
      'type': alarmSoundType.name.toLowerCase(),
    });
  }

  Future<void> _stopTone() async {
    const platform = MethodChannel(kMethodChannelTone);
    try {
      await platform.invokeMethod('stopTone');
    } catch (error) {
      log('Unable to stop the alarm tone: $error', tag: 'AlarmService');
    }
  }
}
