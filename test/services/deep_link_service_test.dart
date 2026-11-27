import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/services/deep_link_service.dart';

void main() {
  test('parses start links with a destination id', () {
    final action = DeepLinkAction.tryParse(
      'wakepoint://start?locationId=abc-123',
    );
    expect(action, isNotNull);
    expect(action!.type, DeepLinkType.start);
    expect(action.locationId, 'abc-123');
  });

  test('parses stop links', () {
    final action = DeepLinkAction.tryParse('wakepoint://stop');
    expect(action?.type, DeepLinkType.stop);
  });

  test('rejects malformed and foreign links', () {
    expect(DeepLinkAction.tryParse(null), isNull);
    expect(DeepLinkAction.tryParse(''), isNull);
    expect(DeepLinkAction.tryParse('https://example.com/start'), isNull);
    expect(DeepLinkAction.tryParse('wakepoint://start'), isNull);
    expect(DeepLinkAction.tryParse('wakepoint://start?locationId='), isNull);
    expect(DeepLinkAction.tryParse('wakepoint://unknown'), isNull);
  });
}
