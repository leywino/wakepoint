import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_location_code/open_location_code.dart';
import 'package:wakepoint/controller/place_search_provider.dart';
import 'package:wakepoint/models/place.dart';
import 'package:wakepoint/utils/exceptions.dart';
import 'package:wakepoint/widgets/auto_complete_textfield.dart';

class _TestPlace implements Place {
  const _TestPlace(this.name, this.address, this.latitude, this.longitude);

  @override
  final String name;
  @override
  final String address;
  @override
  final double latitude;
  @override
  final double longitude;
  @override
  double? get rating => null;
}

class _FakeSearchProvider implements PlacesSearchProvider {
  _FakeSearchProvider(this.handler);

  final Future<List<Place>> Function(String query, CancelToken? token) handler;
  final List<String> queries = [];
  final List<CancelToken?> tokens = [];

  @override
  Future<List<Place>> search({
    required String query,
    required String apiKey,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) {
    queries.add(query);
    tokens.add(cancelToken);
    return handler(query, cancelToken);
  }
}

void main() {
  late TextEditingController controller;
  late _FakeSearchProvider provider;
  late void Function(Place) onSelected;
  Place? selected;

  setUp(() {
    controller = TextEditingController();
    selected = null;
    onSelected = (place) => selected = place;
    provider = _FakeSearchProvider(
      (query, token) async => [
        const _TestPlace('Berlin Hbf', 'Europaplatz 1', 52.525, 13.369),
      ],
    );
  });

  tearDown(() => controller.dispose());

  Future<void> pumpField(
    WidgetTester tester, {
    void Function(double lat, double lng)? onManual,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AutoCompleteTextField(
              controller: controller,
              apiKey: 'test-key',
              searchProvider: provider,
              onPlaceSelected: onSelected,
              onManualLatLngDetected: onManual,
              debounceTime: 300,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('debounces typing into a single request', (tester) async {
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'Ber');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'Berlin');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(provider.queries, ['Berlin']);
    expect(find.text('Berlin Hbf'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('cancels the previous request when the query changes', (
    tester,
  ) async {
    final first = Completer<List<Place>>();
    provider = _FakeSearchProvider((query, token) {
      if (query == 'First') return first.future;
      return Future.value([const _TestPlace('Second', '', 1, 2)]);
    });
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'First');
    await tester.pump(const Duration(milliseconds: 350));
    expect(provider.queries, ['First']);

    await tester.enterText(find.byType(TextField), 'Second');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(provider.tokens.first?.isCancelled, isTrue);
    expect(find.text('Second'), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('shows a loading state while a request is in flight', (
    tester,
  ) async {
    final pending = Completer<List<Place>>();
    provider = _FakeSearchProvider((query, token) => pending.future);
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'Berlin');
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Searching places…'), findsOneWidget);

    pending.complete(const []);
    await tester.pump();
    expect(find.text('No matches'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('reports a network failure and retries', (tester) async {
    provider = _FakeSearchProvider(
      (query, token) async =>
          throw DioException(requestOptions: RequestOptions(path: '/')),
    );
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'Berlin');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(find.text('Search is unavailable right now.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(provider.queries, ['Berlin', 'Berlin']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('selecting a suggestion fills the field', (tester) async {
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'Berlin');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    await tester.tap(find.text('Berlin Hbf'));
    await tester.pump();

    expect(controller.text, 'Berlin Hbf');
    expect(selected?.name, 'Berlin Hbf');
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('one-character queries wait for more input', (tester) async {
    provider = _FakeSearchProvider((query, token) async => const []);
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'B');
    await tester.pump(const Duration(milliseconds: 350));

    expect(provider.queries, isEmpty);
    expect(find.text('No matches'), findsNothing);
  });

  testWidgets('clearing resets the field and the overlay', (tester) async {
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'Berlin');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Berlin Hbf'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(find.text('Berlin Hbf'), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('raw coordinates are detected without a search request', (
    tester,
  ) async {
    double? lat;
    double? lng;
    await pumpField(
      tester,
      onManual: (valueLat, valueLng) {
        lat = valueLat;
        lng = valueLng;
      },
    );

    await tester.enterText(find.byType(TextField), '52.52, 13.405');
    await tester.pump(const Duration(milliseconds: 350));

    expect(lat, 52.52);
    expect(lng, 13.405);
    expect(provider.queries, isEmpty);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('out-of-range coordinates fall back to a search', (tester) async {
    double? lat;
    await pumpField(tester, onManual: (valueLat, valueLng) => lat = valueLat);

    await tester.enterText(find.byType(TextField), '999, 13.405');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(lat, isNull);
    expect(provider.queries, ['999, 13.405']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Plus Codes are decoded without a search request', (
    tester,
  ) async {
    double? lat;
    double? lng;
    final code = PlusCode.encode(
      const LatLng(52.52, 13.405),
      codeLength: 11,
    ).toString();
    await pumpField(
      tester,
      onManual: (valueLat, valueLng) {
        lat = valueLat;
        lng = valueLng;
      },
    );

    await tester.enterText(find.byType(TextField), code);
    await tester.pump(const Duration(milliseconds: 350));

    expect(lat, closeTo(52.52, 0.001));
    expect(lng, closeTo(13.405, 0.001));
    expect(provider.queries, isEmpty);
  });

  testWidgets('stale results cannot replace a newer query', (tester) async {
    final first = Completer<List<Place>>();
    provider = _FakeSearchProvider((query, token) {
      if (query == 'First') return first.future;
      return Future.value([const _TestPlace('Second', '', 1, 2)]);
    });
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'First');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(find.byType(TextField), 'Second');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    first.complete(const [_TestPlace('Stale', '', 3, 4)]);
    await tester.pump();

    expect(find.text('Stale'), findsNothing);
    expect(find.text('Second'), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('shows the provider error message and retries', (tester) async {
    var fail = true;
    provider = _FakeSearchProvider((query, token) async {
      if (fail) throw const PlaceSearchException('Photon is napping.');
      return [const _TestPlace('Recovered', '', 1, 2)];
    });
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'Berlin');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Photon is napping.'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Recovered'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });
}
