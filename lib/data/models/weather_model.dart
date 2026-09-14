class WeatherModel {
  final String cityName;

  /// Country of the resolved location (e.g. "Canada"), for "City, Country"
  /// labels on the saved-cities cards. Empty when the API omits it.
  final String country;

  final double temperature;
  final String weatherCondition;
  final double highTemp;
  final double lowTemp;
  final String iconPath;

  /// Whether it is daytime at the location (from the API's `is_day`). Drives the
  /// day/night home background for clear/cloudy conditions.
  final bool isDay;

  final String airQuality;
  final double uvIndex;
  final String sunrise;
  final String sunset;
  final double windSpeed;
  final String windDirection;
  final int windDegree;
  final double rainFall;
  final double feelsLike;
  final int humidity;
  final double visibility;
  final int pressure;

  final List<HourlyForecastModel> hourlyForecast;
  final List<WeeklyForecastModel> weeklyForecast;

  /// When this snapshot was saved, if it's being shown from the offline cache
  /// because a live fetch failed; null for live data. Lets the UI say how old
  /// the conditions on screen are.
  final DateTime? cachedAt;

  WeatherModel({
    required this.cityName,
    this.country = '',
    required this.temperature,
    required this.weatherCondition,
    required this.highTemp,
    required this.lowTemp,
    required this.iconPath,
    this.isDay = true,
    required this.airQuality,
    required this.uvIndex,
    required this.sunrise,
    this.sunset = '',
    required this.windSpeed,
    required this.windDirection,
    this.windDegree = 0,
    required this.rainFall,
    required this.feelsLike,
    required this.humidity,
    required this.visibility,
    required this.pressure,
    required this.hourlyForecast,
    required this.weeklyForecast,
    this.cachedAt,
  });

  factory WeatherModel.fromJson(
    Map<String, dynamic> json, {
    DateTime? cachedAt,
  }) {
    return WeatherModel(
      cachedAt: cachedAt,
      cityName: json['city_name'] ?? '',
      country: json['country'] ?? '',
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      weatherCondition: json['weather_condition'] ?? '',
      highTemp: (json['high_temp'] ?? 0.0).toDouble(),
      lowTemp: (json['low_temp'] ?? 0.0).toDouble(),
      iconPath: json['icon_path'] ?? '',
      isDay: json['is_day'] ?? true,

      airQuality: json['air_quality'] ?? '',
      uvIndex: (json['uv_index'] ?? 0.0).toDouble(),
      sunrise: json['sunrise'] ?? '',
      sunset: json['sunset'] ?? '',
      windSpeed: (json['wind_speed'] ?? 0.0).toDouble(),
      windDirection: json['wind_direction'] ?? '',
      windDegree: (json['wind_degree'] as num?)?.toInt() ?? 0,
      rainFall: (json['rain_fall'] ?? 0.0).toDouble(),
      feelsLike: (json['feels_like'] ?? 0.0).toDouble(),
      humidity: (json['humidity'] as num?)?.toInt() ?? 0,
      visibility: (json['visibility'] ?? 0.0).toDouble(),
      pressure: (json['pressure'] as num?)?.toInt() ?? 0,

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
      'country': country,
      'temperature': temperature,
      'weather_condition': weatherCondition,
      'high_temp': highTemp,
      'low_temp': lowTemp,
      'icon_path': iconPath,
      'is_day': isDay,
      'air_quality': airQuality,
      'uv_index': uvIndex,
      'sunrise': sunrise,
      'sunset': sunset,
      'wind_speed': windSpeed,
      'wind_direction': windDirection,
      'wind_degree': windDegree,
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
  final int chanceOfRain;
  final bool isActive;

  HourlyForecastModel({
    required this.hour,
    required this.amPm,
    required this.temperature,
    required this.iconPath,
    this.chanceOfRain = 0,
    this.isActive = false,
  });

  factory HourlyForecastModel.fromJson(Map<String, dynamic> json) {
    return HourlyForecastModel(
      hour: (json['hour'] as num?)?.toInt() ?? 12,
      amPm: json['am_pm'] ?? 'AM',
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      iconPath: json['icon_path'] ?? '',
      chanceOfRain: (json['chance_of_rain'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hour': hour,
      'am_pm': amPm,
      'temperature': temperature,
      'icon_path': iconPath,
      'chance_of_rain': chanceOfRain,
      'is_active': isActive,
    };
  }
}

class WeeklyForecastModel {
  final String day;
  final double temperature;
  final String iconPath;
  final int chanceOfRain;

  /// Whether this is the current day (the first forecast day), highlighted in
  /// the weekly strip.
  final bool isActive;

  WeeklyForecastModel({
    required this.day,
    required this.temperature,
    required this.iconPath,
    this.chanceOfRain = 0,
    this.isActive = false,
  });

  factory WeeklyForecastModel.fromJson(Map<String, dynamic> json) {
    return WeeklyForecastModel(
      day: json['day'] ?? 'Mon',
      temperature: (json['temperature'] ?? 0.0).toDouble(),
      iconPath: json['icon_path'] ?? '',
      chanceOfRain: (json['chance_of_rain'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'temperature': temperature,
      'icon_path': iconPath,
      'chance_of_rain': chanceOfRain,
      'is_active': isActive,
    };
  }
}
