import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:weather_app/core/error/app_exception.dart';

/// Thin HTTP client for the Mapbox Geocoding v6 API, used by the map location
/// picker. Uses the public `pk.` access token only (no secret token needed) —
/// the same token that authenticates the raster map tiles.
///
/// Mirrors [WeatherApiService]: reads the key through a dotenv guard, returns
/// the raw JSON body (decoding is left to the repository so it can run off the
/// UI isolate), and normalizes failures into typed [AppException]s.
class MapboxGeocodingService {
  static const String _host = 'api.mapbox.com';
  static const String _forwardPath = '/search/geocode/v6/forward';
  static const String _reversePath = '/search/geocode/v6/reverse';
  static const Duration _timeout = Duration(seconds: 12);

  // One client for the whole app: each `http.get` would otherwise open (and
  // discard) its own connection.
  static final http.Client _client = http.Client();

  final String _apiKey = dotenv.isInitialized
      ? (dotenv.env['MAP_BOX_API_KEY'] ?? '')
      : '';

  /// Whether a token is present. The picker uses this to show a graceful
  /// "map unavailable" state instead of a blank map when the key is missing.
  bool get hasKey => _apiKey.isNotEmpty;

  /// Forward geocoding: place name/address text → candidate places.
  Future<String> fetchForwardBody(String query) {
    return _get(_forwardPath, {'q': query, 'limit': '6'});
  }

  /// Reverse geocoding: a coordinate → the place it falls in. Longitude first,
  /// per the Mapbox API.
  Future<String> fetchReverseBody(double lon, double lat) {
    return _get(_reversePath, {
      'longitude': '$lon',
      'latitude': '$lat',
      'limit': '1',
    });
  }

  Future<String> _get(String path, Map<String, String> params) async {
    if (_apiKey.isEmpty) {
      throw const ApiKeyException();
    }

    final url = Uri.https(_host, path, {...params, 'access_token': _apiKey});

    final http.Response response;
    try {
      response = await _client.get(url).timeout(_timeout);
    } on SocketException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException();
    }

    if (response.statusCode == 200) {
      return response.body;
    }

    throw _mapErrorResponse(response);
  }

  AppException _mapErrorResponse(http.Response response) {
    // 401 (no/invalid token) and 403 (token not authorized) are key problems.
    if (response.statusCode == 401 || response.statusCode == 403) {
      return const ApiKeyException();
    }
    return const ServerException();
  }
}
