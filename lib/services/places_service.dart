import 'package:dio/dio.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/predictions_google/google_place_adapter.dart';
import 'package:wakepoint/models/predictions_google/google_places_response.dart';
import 'package:wakepoint/models/predictions_ola/ola_places.dart';
import 'package:wakepoint/models/predictions_ola/predictions.dart';
import 'package:wakepoint/utils/utils.dart';

const String _logTag = 'PlacesService';
void logHere(String message) => log(message, tag: _logTag);

class PlacesService {
  PlacesService({Dio? dio}) : _dio = dio ?? Dio() {
    _dio.options.connectTimeout ??= const Duration(seconds: 8);
    _dio.options.sendTimeout ??= const Duration(seconds: 8);
    _dio.options.receiveTimeout ??= const Duration(seconds: 8);
  }

  final Dio _dio;

  // LOW-LEVEL (optional): raw Ola response
  Future<Predictions?> fetchOlaRaw({
    required String apiKey,
    required String query,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) async {
    try {
      String baseUrl = endpointAutocomplete;
      String location = (lat != null && lng != null)
          ? '&location=$lat%2C$lng'
          : '';
      String types = '&types=locality';
      String url =
          '$baseUrl?input=${Uri.encodeComponent(query)}$location$types&api_key=$apiKey';

      logHere('Fetching place predictions');

      final response = await _dio.get(url, cancelToken: cancelToken);

      return Predictions.fromJson(response.data);
    } catch (e) {
      logHere('Error fetching Ola predictions: $e');
      return null;
    }
  }

  // HIGH-LEVEL: what your app should actually use
  Future<List<OlaPlace>> fetchOlaPlaces({
    required String apiKey,
    required String query,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) async {
    final predictions = await fetchOlaRaw(
      apiKey: apiKey,
      query: query,
      lat: lat,
      lng: lng,
      cancelToken: cancelToken,
    );

    if (predictions?.predictions == null) return [];

    return predictions!.predictions!.map(OlaPlace.fromPrediction).toList();
  }

  /// Returns the search results, or an empty list when the lookup fails.
  ///
  /// Place search is a convenience: a rejected key, exhausted quota or lost
  /// network must never crash the search field, so failures are logged with
  /// an actionable hint and treated as "no results".
  Future<List<GooglePlace>> fetchGooglePlaces({
    required String apiKey,
    required String query,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) async {
    if (apiKey.trim().isEmpty) {
      logHere(
        'No Google Places API key configured, skipping place lookup. '
        'Build with --dart-define=GOOGLE_PLACES_API_KEY=<key>.',
      );
      return [];
    }

    try {
      final response = await _dio.post(
        googlePlacesSearchEndpoint,
        options: Options(
          headers: {
            'X-Goog-Api-Key': apiKey,
            'X-Goog-FieldMask':
                'places.displayName,places.formattedAddress,'
                'places.location,places.rating',
          },
        ),
        data: {
          'textQuery': query,
          if (lat != null && lng != null)
            'locationBias': {
              'circle': {
                'center': {'latitude': lat, 'longitude': lng},
                'radius': 5000,
              },
            },
        },
        cancelToken: cancelToken,
      );

      final parsed = GooglePlacesResponse.fromJson(
        response.data as Map<String, dynamic>,
      );

      return parsed.places?.map((dto) => GooglePlace(dto)).toList() ?? [];
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        logHere('Google place lookup cancelled');
        return [];
      }
      logHere(_describeGooglePlacesError(e));
      return [];
    } catch (e) {
      logHere('Unexpected error fetching Google places: $e');
      return [];
    }
  }

  String _describeGooglePlacesError(DioException e) {
    final status = e.response?.statusCode;
    final details = e.response?.data;

    switch (status) {
      case 400:
        return 'Google Places rejected the request (400). Check the '
            'X-Goog-FieldMask and the request body. Details: $details';
      case 401:
      case 403:
        return 'Google Places rejected the API key ($status). Enable the '
            '"Places API (New)" for this key, remove API restrictions that '
            'block mobile/web calls, check billing, and make sure the key is '
            'passed at build time. Details: $details';
      case 429:
        return 'Google Places quota exceeded (429). Details: $details';
      default:
        return 'Google Places request failed '
            '(${status ?? e.type.name}): ${e.message ?? details}';
    }
  }
}
