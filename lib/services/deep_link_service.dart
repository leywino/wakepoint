import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wakepoint/utils/logger.dart';

part 'deep_link_service.g.dart';

enum DeepLinkType { start, stop }

class DeepLinkAction {
  const DeepLinkAction({required this.type, this.locationId, this.raw});

  final DeepLinkType type;
  final String? locationId;
  final String? raw;

  /// Parses `wakepoint://start?locationId=...` and `wakepoint://stop`.
  /// Returns null for links that do not belong to WakePoint or are malformed.
  static DeepLinkAction? tryParse(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'wakepoint') return null;
    final host = uri.host.toLowerCase();
    if (host == 'stop') {
      return DeepLinkAction(type: DeepLinkType.stop, raw: value);
    }
    if (host == 'start') {
      final id = uri.queryParameters['locationId']?.trim();
      if (id == null || id.isEmpty) return null;
      return DeepLinkAction(
        type: DeepLinkType.start,
        locationId: id,
        raw: value,
      );
    }
    return null;
  }
}

abstract class DeepLinkService {
  /// Registers the handler and immediately delivers a cold-start link, if any.
  Future<void> initialize(DeepLinkHandler handler);

  void dispose();
}

typedef DeepLinkHandler = void Function(DeepLinkAction action);

class PlatformDeepLinkService implements DeepLinkService {
  static const MethodChannel _channel = MethodChannel(
    'com.leywin.wakepoint/deeplinks',
  );

  String? _lastRaw;

  @override
  Future<void> initialize(DeepLinkHandler handler) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'deepLink' && call.arguments is String) {
        _deliver(call.arguments as String, handler);
      }
    });
    try {
      final initial = await _channel.invokeMethod<String>('getInitialLink');
      _deliver(initial, handler);
    } on MissingPluginException {
      // Deep links are unavailable on this platform/build.
    } on PlatformException catch (error) {
      log('Unable to read the initial deep link: $error', tag: 'DeepLink');
    }
  }

  void _deliver(String? raw, DeepLinkHandler handler) {
    if (raw == null || raw.isEmpty) return;
    // Native side may deliver the same cold-start link twice (activity create
    // plus a queued event). Ignore an immediate repeat.
    if (_lastRaw == raw) return;
    _lastRaw = raw;
    final action = DeepLinkAction.tryParse(raw);
    if (action == null) {
      log('Ignoring unsupported WakePoint link: $raw', tag: 'DeepLink');
      return;
    }
    handler(action);
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
  }
}

@Riverpod(keepAlive: true)
DeepLinkService deepLinkService(Ref ref) => PlatformDeepLinkService();
