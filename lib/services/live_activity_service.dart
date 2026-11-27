import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/utils/logger.dart';

part 'live_activity_service.g.dart';

/// Narrow boundary around ActivityKit. Live Activities are a presentation
/// layer only: tracking and alarms never depend on this service succeeding.
abstract class LiveActivityService {
  Future<bool> isSupported();

  Future<void> start({
    required String tripId,
    required String destinationName,
    double? distanceMeters,
    bool isApproaching = false,
  });

  Future<void> update({
    required String tripId,
    required String destinationName,
    double? distanceMeters,
    bool isApproaching = false,
  });

  Future<void> end({required String tripId, bool completed = false});
}

class PlatformLiveActivityService implements LiveActivityService {
  static const MethodChannel _channel = MethodChannel(
    'com.leywin.wakepoint/live_activity',
  );

  @override
  Future<bool> isSupported() async {
    try {
      return await _channel.invokeMethod<bool>('isSupported') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> start({
    required String tripId,
    required String destinationName,
    double? distanceMeters,
    bool isApproaching = false,
  }) => _invoke('start', {
    'tripId': tripId,
    'destinationName': destinationName,
    'distanceMeters': distanceMeters,
    'isApproaching': isApproaching,
  });

  @override
  Future<void> update({
    required String tripId,
    required String destinationName,
    double? distanceMeters,
    bool isApproaching = false,
  }) => _invoke('update', {
    'tripId': tripId,
    'destinationName': destinationName,
    'distanceMeters': distanceMeters,
    'isApproaching': isApproaching,
  });

  @override
  Future<void> end({required String tripId, bool completed = false}) =>
      _invoke('end', {'tripId': tripId, 'completed': completed});

  Future<void> _invoke(String method, Map<String, dynamic> args) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // Not an iOS build with the ActivityKit bridge.
    } on PlatformException catch (error) {
      log('Live Activity $method failed: $error', tag: 'LiveActivity');
    }
  }
}

@Riverpod(keepAlive: true)
LiveActivityService liveActivityService(Ref ref) =>
    PlatformLiveActivityService();
