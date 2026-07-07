import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:weather_app/data/models/weather_model.dart';

class WeatherApiService {
  static const String _baseUrl = 'https://api.weatherapi.com/v1';
  final String _apiKey = dotenv.env['WEATHER_API_KEY'] ?? '';

  Future<WeatherModel> fetchWeatherData(String city) async {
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
        final Map<String, dynamic> data = json.decode(response.body);
        return _mapToModel(data);
      } else {
        throw Exception(
          'Failed to load weather data: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error fetching weather: $e');
    }
  }

  WeatherModel _mapToModel(Map<String, dynamic> data) {
    final current = data['current'];
    final location = data['location'];
    final forecast = data['forecast'];

    final List forecastDays = forecast['forecastday'];
    final today = forecastDays.isNotEmpty ? forecastDays[0] : null;
    final todayAstro = today != null ? today['astro'] : null;
    final todayDay = today != null ? today['day'] : null;

    List<HourlyForecastModel> hourlyList = [];
    if (today != null && today['hour'] != null) {
      final List hours = today['hour'];
      hourlyList = hours.map((hourData) {
        final timeString = hourData['time'];
        final hourVal = int.parse(timeString.split(' ')[1].split(':')[0]);
        final amPm = hourVal >= 12 ? 'PM' : 'AM';
        final displayHour = hourVal % 12 == 0 ? 12 : hourVal % 12;

        return HourlyForecastModel(
          hour: displayHour,
          amPm: amPm,
          temperature: (hourData['temp_c'] ?? 0.0).toDouble(),
          iconPath: _mapConditionToAssetPath(
            hourData['condition']['text'],
            hourData['is_day'] == 1,
          ),
          isActive: false,
        );
      }).toList();
    }

    List<WeeklyForecastModel> weeklyList = [];
    if (forecastDays.isNotEmpty) {
      weeklyList = forecastDays.map((dayData) {
        final dateString = dayData['date'];
        final date = DateTime.parse(dateString);
        final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final dayName = weekdays[date.weekday - 1];

        return WeeklyForecastModel(
          day: dayName,
          temperature: (dayData['day']['avgtemp_c'] ?? 0.0).toDouble(),
          iconPath: _mapConditionToAssetPath(
            dayData['day']['condition']['text'],
            true,
          ),
        );
      }).toList();
    }

    final aqiIndex = current['air_quality']?['gb-defra-index'] ?? 1;
    String aqiText = '1-Low Health Risk';
    if (aqiIndex <= 3) {
      aqiText = '$aqiIndex-Low Health Risk';
    } else if (aqiIndex <= 6) {
      aqiText = '$aqiIndex-Moderate Health Risk';
    } else if (aqiIndex <= 9) {
      aqiText = '$aqiIndex-High Health Risk';
    } else {
      aqiText = '$aqiIndex-Very High Risk';
    }

    return WeatherModel(
      cityName: location['name'] ?? '',
      temperature: (current['temp_c'] ?? 0.0).toDouble(),
      weatherCondition: current['condition']['text'] ?? '',
      highTemp: (todayDay?['maxtemp_c'] ?? 0.0).toDouble(),
      lowTemp: (todayDay?['mintemp_c'] ?? 0.0).toDouble(),
      iconPath: _mapConditionToAssetPath(
        current['condition']['text'],
        current['is_day'] == 1,
      ),

      airQuality: aqiText,
      uvIndex: (current['uv'] ?? 0.0).toDouble(),
      sunrise: todayAstro?['sunrise'] ?? '',
      windSpeed: (current['wind_kph'] ?? 0.0).toDouble(),
      windDirection: current['wind_dir'] ?? 'N',
      rainFall: (current['precip_mm'] ?? 0.0).toDouble(),
      feelsLike: (current['feelslike_c'] ?? 0.0).toDouble(),
      humidity: current['humidity'] ?? 0,
      visibility: (current['vis_km'] ?? 0.0).toDouble(),
      pressure: current['pressure_mb']?.toInt() ?? 0,

      hourlyForecast: hourlyList,
      weeklyForecast: weeklyList,
    );
  }

  String _mapConditionToAssetPath(String condition, bool isDay) {
    final lowerCondition = condition.toLowerCase();
    if (lowerCondition.contains('rain')) {
      return isDay
          ? 'assets/icons/big_icons/Sun cloud mid rain.png'
          : 'assets/icons/big_icons/Moon cloud mid rain.png';
    } else if (lowerCondition.contains('cloud') ||
        lowerCondition.contains('overcast')) {
      return isDay
          ? 'assets/icons/big_icons/Sun cloud fast wind.png'
          : 'assets/icons/big_icons/Moon cloud fast wind.png';
    } else if (lowerCondition.contains('tornado') ||
        lowerCondition.contains('storm') ||
        lowerCondition.contains('thunder')) {
      return 'assets/icons/big_icons/Tornado.png';
    } else {
      return isDay
          ? 'assets/icons/big_icons/Sun cloud fast wind.png'
          : 'assets/icons/big_icons/Moon cloud fast wind.png';
    }
  }
}
