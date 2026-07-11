import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/service/weather_api_service.dart';

class WeatherRepository {
  final WeatherApiService _apiService;

  WeatherRepository({WeatherApiService? apiService})
    : _apiService = apiService ?? WeatherApiService();

  Future<WeatherModel> getWeatherForCity(String city) async {
    try {
      final rawData = await _apiService.fetchWeatherData(city);
      return _mapToModel(rawData);
    } on AppException {
      // Already typed by the service — let it flow through untouched.
      rethrow;
    } catch (e) {
      // A parsing/mapping failure means the response wasn't what we expected;
      // surface it as a server-side problem rather than a raw exception.
      throw const ServerException();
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
            isSmall: true,
          ),
          chanceOfRain: hourData['chance_of_rain'] ?? 0,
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
          chanceOfRain: dayData['day']['daily_chance_of_rain'] ?? 0,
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
      sunset: todayAstro?['sunset'] ?? '',
      windSpeed: (current['wind_kph'] ?? 0.0).toDouble(),
      windDirection: current['wind_dir'] ?? 'N',
      windDegree: current['wind_degree'] ?? 0,
      rainFall: (current['precip_mm'] ?? 0.0).toDouble(),
      feelsLike: (current['feelslike_c'] ?? 0.0).toDouble(),
      humidity: current['humidity'] ?? 0,
      visibility: (current['vis_km'] ?? 0.0).toDouble(),
      pressure: current['pressure_mb']?.toInt() ?? 0,

      hourlyForecast: hourlyList,
      weeklyForecast: weeklyList,
    );
  }

  String _mapConditionToAssetPath(
    String condition,
    bool isDay, {
    bool isSmall = false,
  }) {
    final folder = isSmall
        ? 'assets/icons/small_icons'
        : 'assets/icons/big_icons';
    final lowerCondition = condition.toLowerCase();

    if (lowerCondition.contains('rain') || lowerCondition.contains('drizzle')) {
      return isDay
          ? '$folder/Sun cloud mid rain.png'
          : '$folder/Moon cloud mid rain.png';
    } else if (lowerCondition.contains('tornado') ||
        lowerCondition.contains('storm') ||
        lowerCondition.contains('thunder')) {
      return '$folder/Tornado.png';
    } else {
      return isDay
          ? '$folder/Sun cloud angled rain.png'
          : '$folder/Moon cloud fast wind.png';
    }
  }
}
