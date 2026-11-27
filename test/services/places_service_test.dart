import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/services/places_service.dart';

class StubAdapter implements HttpClientAdapter {
  StubAdapter({required this.statusCode, this.body = '{}'});

  final int statusCode;
  final String body;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

PlacesService serviceWith(StubAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  return PlacesService(dio: dio);
}

void main() {
  const apiKey = 'test-key';

  test(
    '403 from Google Places returns no results instead of throwing',
    () async {
      final adapter = StubAdapter(
        statusCode: 403,
        body: jsonEncode({
          'error': {'code': 403, 'message': 'API key not valid.'},
        }),
      );
      final service = serviceWith(adapter);

      final places = await service.fetchGooglePlaces(
        apiKey: apiKey,
        query: 'cafe',
      );

      expect(places, isEmpty);
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.headers['X-Goog-Api-Key'], apiKey);
    },
  );

  test('does not call Google Places without an API key', () async {
    final adapter = StubAdapter(statusCode: 200);
    final service = serviceWith(adapter);

    final places = await service.fetchGooglePlaces(apiKey: '  ', query: 'cafe');

    expect(places, isEmpty);
    expect(adapter.requests, isEmpty);
  });

  test('network errors return no results instead of throwing', () async {
    final service = PlacesService(
      dio: Dio()
        ..httpClientAdapter = StubAdapter(statusCode: 500, body: 'oops'),
    );

    expect(
      await service.fetchGooglePlaces(apiKey: apiKey, query: 'cafe'),
      isEmpty,
    );
  });

  test('parses places from a successful response', () async {
    final adapter = StubAdapter(
      statusCode: 200,
      body: jsonEncode({
        'places': [
          {
            'displayName': {'text': 'Blue Bottle'},
            'formattedAddress': '1 Main St',
            'location': {'latitude': 1.5, 'longitude': 2.5},
            'rating': 4.5,
          },
        ],
      }),
    );
    final service = serviceWith(adapter);

    final places = await service.fetchGooglePlaces(
      apiKey: apiKey,
      query: 'coffee',
      lat: 1,
      lng: 2,
    );

    expect(places.single.name, 'Blue Bottle');
    expect(places.single.latitude, 1.5);
    expect(adapter.requests.single.data['locationBias'], isNotNull);
  });
}
