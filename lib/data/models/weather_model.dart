class WeatherModel {
  final String cityName;
  final double temperature;
  final String weatherCondition;
  final double highTemp;
  final double lowTemp;
  final String iconPath;

  final String airQuality;
  final double uvIndex;
  final String sunrise;
  final double windSpeed;
  final String windDirection;
  final double rainFall;
  final double feelsLike;
  final int humidity;
  final double visibility;
  final int pressure;

  final List<HourlyForecastModel> hourlyForecast;
  final List<WeeklyForecastModel> weeklyForecast;

  WeatherModel({
    required this.cityName,
    required this.temperature,
    required this.weatherCondition,
    required this.highTemp,
    required this.lowTemp,
    required this.iconPath,
    required this.airQuality,
    required this.uvIndex,
    required this.sunrise,
    required this.windSpeed,
    required this.windDirection,
    required this.rainFall,
    required this.feelsLike,
    required this.humidity,
    required this.visibility,
    required this.pressure,
    required this.hourlyForecast,
    required this.weeklyForecast,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      cityName: json['city_name'] ?? '',
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      weatherCondition: json['weather_condition'] ?? '',
      highTemp: (json['high_temp'] ?? 0.0).toDouble(),
      lowTemp: (json['low_temp'] ?? 0.0).toDouble(),
      iconPath: json['icon_path'] ?? '',

      airQuality: json['air_quality'] ?? '',
      uvIndex: (json['uv_index'] ?? 0.0).toDouble(),
      sunrise: json['sunrise'] ?? '',
      windSpeed: (json['wind_speed'] ?? 0.0).toDouble(),
      windDirection: json['wind_direction'] ?? '',
      rainFall: (json['rain_fall'] ?? 0.0).toDouble(),
      feelsLike: (json['feels_like'] ?? 0.0).toDouble(),
      humidity: json['humidity'] ?? 0,
      visibility: (json['visibility'] ?? 0.0).toDouble(),
      pressure: json['pressure'] ?? 0,

      hourlyForecast: json['hourly_forecast'] != null
          ? (json['hourly_forecast'] as List)
                .map((item) => HourlyForecastModel.fromJson(item))
                .toList()
          : [],

      weeklyForecast: json['weekly_forecast'] != null
          ? (json['weekly_forecast'] as List)
                .map((item) => WeeklyForecastModel.fromJson(item))
                .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'city_name': cityName,
      'temperature': temperature,
      'weather_condition': weatherCondition,
      'high_temp': highTemp,
      'low_temp': lowTemp,
      'icon_path': iconPath,
      'air_quality': airQuality,
      'uv_index': uvIndex,
      'sunrise': sunrise,
      'wind_speed': windSpeed,
      'wind_direction': windDirection,
      'rain_fall': rainFall,
      'feels_like': feelsLike,
      'humidity': humidity,
      'visibility': visibility,
      'pressure': pressure,
      'hourly_forecast': hourlyForecast.map((e) => e.toJson()).toList(),
      'weekly_forecast': weeklyForecast.map((e) => e.toJson()).toList(),
    };
  }
}

class HourlyForecastModel {
  final int hour;
  final String amPm;
  final double temperature;
  final String iconPath;
  final bool isActive;

  HourlyForecastModel({
    required this.hour,
    required this.amPm,
    required this.temperature,
    required this.iconPath,
    this.isActive = false,
  });

  factory HourlyForecastModel.fromJson(Map<String, dynamic> json) {
    return HourlyForecastModel(
      hour: json['hour'] ?? 12,
      amPm: json['am_pm'] ?? 'AM',
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      iconPath: json['icon_path'] ?? '',
      isActive: json['is_active'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hour': hour,
      'am_pm': amPm,
      'temperature': temperature,
      'icon_path': iconPath,
      'is_active': isActive,
    };
  }
}

class WeeklyForecastModel {
  final String day;
  final double temperature;
  final String iconPath;

  WeeklyForecastModel({
    required this.day,
    required this.temperature,
    required this.iconPath,
  });

  factory WeeklyForecastModel.fromJson(Map<String, dynamic> json) {
    return WeeklyForecastModel(
      day: json['day'] ?? 'Mon',
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      iconPath: json['icon_path'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'day': day, 'temperature': temperature, 'icon_path': iconPath};
  }
}
