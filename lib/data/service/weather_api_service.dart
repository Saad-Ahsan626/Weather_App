import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:weather_app/core/error/app_exception.dart';

class WeatherApiService {
  static const String _host = 'api.weatherapi.com';
  static const String _forecastPath = '/v1/forecast.json';
  static const String _searchPath = '/v1/search.json';
  static const Duration _timeout = Duration(seconds: 12);

  // One client for the whole app: each `http.get` would otherwise open (and
  // discard) its own connection.
  static final http.Client _client = http.Client();

  // Guard against dotenv not being initialized (e.g. a missing/unreadable .env
  // that main() caught) so accessing `env` never throws; an empty key then
  // surfaces as a typed ApiKeyException below.
  final String _apiKey = dotenv.isInitialized
      ? (dotenv.env['WEATHER_API_KEY'] ?? '')
      : '';

  /// Fetches the raw forecast response body (JSON string). Decoding is left to
  /// the caller so it can happen off the UI isolate (see [WeatherRepository]).
  Future<String> fetchWeatherBody(String city) async {
    if (_apiKey.isEmpty) {
      throw const ApiKeyException();
    }

    // 3 days, matching the home screen's 3-day strip (and the free plan's
    // limit). Uri.https percent-encodes query values, so city names with
    // spaces or accents (e.g. "New York", "São Paulo") produce a valid URI.
    final url = Uri.https(_host, _forecastPath, {
      'key': _apiKey,
      'q': city,
      'days': '3',
      'aqi': 'yes',
      'alerts': 'no',
    });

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

  /// Fetches the raw autocomplete/search results (JSON array string) for a
  /// partial [query], used by the city-search type-ahead.
  Future<String> fetchSearchBody(String query) async {
    if (_apiKey.isEmpty) {
      throw const ApiKeyException();
    }

    final url = Uri.https(_host, _searchPath, {'key': _apiKey, 'q': query});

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

  /// Translates a non-200 response into a typed [AppException] using both the
  /// HTTP status and WeatherAPI's structured error code (`error.code`).
  AppException _mapErrorResponse(http.Response response) {
    int? apiCode;
    try {
      final body = json.decode(response.body);
      apiCode = body is Map ? (body['error']?['code'] as int?) : null;
    } catch (_) {
      // Body wasn't JSON; fall back to the HTTP status alone.
    }

    // Key problems: 1002 (no key), 2006 (invalid key), 2008 (disabled key).
    const keyCodes = {1002, 2006, 2008};
    if (keyCodes.contains(apiCode) ||
        response.statusCode == 401 ||
        response.statusCode == 403) {
      return const ApiKeyException();
    }

    // Bad location query: 1003/1005/1006, or a plain 400.
    const notFoundCodes = {1003, 1005, 1006};
    if (notFoundCodes.contains(apiCode) || response.statusCode == 400) {
      return const CityNotFoundException();
    }

    if (response.statusCode >= 500) {
      return const ServerException();
    }

    return const ServerException();
  }
}
