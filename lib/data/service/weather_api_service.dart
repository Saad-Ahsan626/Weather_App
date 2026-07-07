import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class WeatherApiService {
  static const String _baseUrl = 'https://api.weatherapi.com/v1';
  final String _apiKey = dotenv.env['WEATHER_API_KEY'] ?? '';

  Future<Map<String, dynamic>> fetchWeatherData(String city) async {
    if (_apiKey.isEmpty) {
      throw Exception('Weather API key is not configured in .env file');
    }

    // 7 Days
    final url = Uri.parse(
      '$_baseUrl/forecast.json?key=$_apiKey&q=$city&days=7&aqi=yes&alerts=no',
    );

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Failed to load weather data: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error fetching weather: $e');
    }
  }
}
