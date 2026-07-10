import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:weather_app/core/error/app_exception.dart';

class WeatherApiService {
  static const String _baseUrl = 'https://api.weatherapi.com/v1';
  static const Duration _timeout = Duration(seconds: 12);

  final String _apiKey = dotenv.env['WEATHER_API_KEY'] ?? '';

  Future<Map<String, dynamic>> fetchWeatherData(String city) async {
    if (_apiKey.isEmpty) {
      throw const ApiKeyException();
    }

    // 7 Days
    final url = Uri.parse(
      '$_baseUrl/forecast.json?key=$_apiKey&q=$city&days=7&aqi=yes&alerts=no',
    );

    final http.Response response;
    try {
      response = await http.get(url).timeout(_timeout);
    } on SocketException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException();
    }

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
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
