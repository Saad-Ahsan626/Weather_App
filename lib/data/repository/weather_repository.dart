import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/utils/concurrency_gate.dart';
import 'package:weather_app/data/models/city_suggestion.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/service/weather_api_service.dart';

/// Decodes the raw response body and maps it to a [WeatherModel]. Top-level (and
/// using only static helpers) so it can run in a background isolate via
/// [compute] — keeping JSON decode + mapping off the UI thread so a large or
/// slow parse can't jank the interface or trip an ANR.
WeatherModel _parseWeatherResponse(String body) {
  final data = json.decode(body) as Map<String, dynamic>;
  return WeatherRepository._mapToModel(data);
}

class WeatherRepository {
  final WeatherApiService _apiService;

  // Caps concurrent weather fetches app-wide (shared across all instances), so
  // opening a list of saved cities doesn't fire every request and spawn every
  // parse isolate at the same moment. A few run at once; the rest queue.
  static final ConcurrencyGate _fetchGate = ConcurrencyGate(3);

  WeatherRepository({WeatherApiService? apiService})
    : _apiService = apiService ?? WeatherApiService();

  Future<WeatherModel> getWeatherForCity(String city) {
    return _fetchGate.run(() => _fetchAndParse(city));
  }

  Future<WeatherModel> _fetchAndParse(String city) async {
    try {
      final body = await _apiService.fetchWeatherBody(city);
      // Decode + map on a background isolate to keep the UI thread responsive.
      return await compute(_parseWeatherResponse, body);
    } on AppException {
      // Already typed by the service — let it flow through untouched.
      rethrow;
    } catch (e) {
      // A parsing/mapping failure means the response wasn't what we expected;
      // surface it as a server-side problem rather than a raw exception.
      throw const ServerException();
    }
  }

  /// Autocomplete: returns place suggestions matching a partial [query]. Queries
  /// shorter than 2 characters are skipped (too noisy) and return empty.
  Future<List<CitySuggestion>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    try {
      final body = await _apiService.fetchSearchBody(trimmed);
      final decoded = json.decode(body);
      if (decoded is! List) return const [];
      final results = <CitySuggestion>[];
      for (final item in decoded) {
        final map = item is Map ? item : const {};
        final name = map['name'];
        if (name is! String || name.isEmpty) continue;
        results.add(
          CitySuggestion(
            name: name,
            region: map['region'] is String ? map['region'] as String : '',
            country: map['country'] is String ? map['country'] as String : '',
            lat: (map['lat'] as num?)?.toDouble() ?? 0,
            lon: (map['lon'] as num?)?.toDouble() ?? 0,
          ),
        );
      }
      return results;
    } on AppException {
      rethrow;
    } catch (_) {
      throw const ServerException();
    }
  }

  static WeatherModel _mapToModel(Map<String, dynamic> data) {
    // Every nested lookup is coerced defensively: a missing key, a null, or an
    // unexpected type yields a sensible default instead of throwing and losing
    // the whole response.
    final current = _asMap(data['current']);
    final location = _asMap(data['location']);
    final forecast = _asMap(data['forecast']);

    // A 200 response without these isn't weather — better to say the service
    // had a problem than to render a city called "" at 0°.
    if (current.isEmpty || location.isEmpty) throw const ServerException();

    final List forecastDays = forecast['forecastday'] is List
        ? forecast['forecastday'] as List
        : const [];
    final today = forecastDays.isNotEmpty ? _asMap(forecastDays[0]) : const {};
    final todayAstro = _asMap(today['astro']);
    final todayDay = _asMap(today['day']);

    // Current local hour at the queried location, used to drop already-elapsed
    // hours and to highlight the current one. Falls back to the device hour
    // (not 0) so a missing localtime doesn't flag midnight as "now".
    final int currentHour =
        _hourOf(location['localtime']) ?? DateTime.now().hour;

    final hourlyList = _buildHourly(forecastDays, currentHour);
    final weeklyList = _buildWeekly(forecastDays);

    final bool isDay = _toInt(current['is_day']) == 1;
    // WeatherAPI returns the *day* label ("Sunny") for a clear sky even at
    // night; show the correct night label ("Clear") so the card doesn't read
    // "Sunny" after dark.
    final String conditionText = _nightAwareCondition(
      _str(_asMap(current['condition'])['text']),
      isDay,
    );

    // Air quality is only reported when the payload actually carries it — a
    // default would invent a health rating the service never gave us. Absent,
    // it stays empty and the card shows a dash.
    final int? aqiIndex = _toIntOrNull(
      _asMap(current['air_quality'])['gb-defra-index'],
    );
    String aqiText;
    if (aqiIndex == null) {
      aqiText = '';
    } else if (aqiIndex <= 3) {
      aqiText = '$aqiIndex-Low Health Risk';
    } else if (aqiIndex <= 6) {
      aqiText = '$aqiIndex-Moderate Health Risk';
    } else if (aqiIndex <= 9) {
      aqiText = '$aqiIndex-High Health Risk';
    } else {
      aqiText = '$aqiIndex-Very High Risk';
    }

    return WeatherModel(
      cityName: _str(location['name']),
      country: _str(location['country']),
      temperature: _toDouble(current['temp_c']),
      weatherCondition: conditionText,
      highTemp: _toDouble(todayDay['maxtemp_c']),
      lowTemp: _toDouble(todayDay['mintemp_c']),
      iconPath: _mapConditionToAssetPath(conditionText, isDay),
      isDay: isDay,

      airQuality: aqiText,
      uvIndex: _toDouble(current['uv']),
      sunrise: _str(todayAstro['sunrise']),
      sunset: _str(todayAstro['sunset']),
      windSpeed: _toDouble(current['wind_kph']),
      windDirection: _str(current['wind_dir'], 'N'),
      windDegree: _toInt(current['wind_degree']),
      rainFall: _toDouble(current['precip_mm']),
      feelsLike: _toDouble(current['feelslike_c']),
      humidity: _toInt(current['humidity']),
      visibility: _toDouble(current['vis_km']),
      pressure: _toInt(current['pressure_mb']),

      hourlyForecast: hourlyList,
      weeklyForecast: weeklyList,
    );
  }

  /// Builds the hourly strip starting one hour *before* the current local hour,
  /// so the current hour sits at the second position (previous hour, now, next
  /// hour, …) and is flagged [isActive]. Rolls into the next forecast day and is
  /// capped at 24 entries. At midnight there is no earlier hour in today's data,
  /// so the current hour is first.
  static List<HourlyForecastModel> _buildHourly(
    List forecastDays,
    int currentHour,
  ) {
    // Show the hour just before "now" as the leading item.
    final int fromHour = currentHour - 1;
    final result = <HourlyForecastModel>[];
    for (
      var dayIndex = 0;
      dayIndex < forecastDays.length && result.length < 24;
      dayIndex++
    ) {
      final day = _asMap(forecastDays[dayIndex]);
      final hours = day['hour'] is List ? day['hour'] as List : const [];
      final bool isToday = dayIndex == 0;
      for (final h in hours) {
        if (result.length >= 24) break;
        final hourData = _asMap(h);
        final hourVal = _hourOf(hourData['time']);
        if (hourVal == null) continue;
        // On today, keep from one hour before "now" so the current hour is the
        // second badge.
        if (isToday && hourVal < fromHour) continue;
        final amPm = hourVal >= 12 ? 'PM' : 'AM';
        final displayHour = hourVal % 12 == 0 ? 12 : hourVal % 12;
        result.add(
          HourlyForecastModel(
            hour: displayHour,
            amPm: amPm,
            temperature: _toDouble(hourData['temp_c']),
            iconPath: _mapConditionToAssetPath(
              _str(_asMap(hourData['condition'])['text']),
              _toInt(hourData['is_day']) == 1,
              isSmall: true,
            ),
            chanceOfRain: _toInt(hourData['chance_of_rain']),
            isActive: isToday && hourVal == currentHour,
          ),
        );
      }
    }
    return result;
  }

  /// Builds the weekly strip. The forecast starts at today, so the first day is
  /// flagged [WeeklyForecastModel.isActive] to highlight it (the API returns no
  /// past days, so there is no "yesterday" to lead with).
  static List<WeeklyForecastModel> _buildWeekly(List forecastDays) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final result = <WeeklyForecastModel>[];
    for (var i = 0; i < forecastDays.length; i++) {
      final dayData = _asMap(forecastDays[i]);
      final date = DateTime.tryParse(_str(dayData['date']));
      final dayName = date != null ? weekdays[date.weekday - 1] : 'Mon';
      final day = _asMap(dayData['day']);
      result.add(
        WeeklyForecastModel(
          day: dayName,
          temperature: _toDouble(day['avgtemp_c']),
          iconPath: _mapConditionToAssetPath(
            _str(_asMap(day['condition'])['text']),
            true,
          ),
          chanceOfRain: _toInt(day['daily_chance_of_rain']),
          isActive: i == 0, // the first forecast day is today
        ),
      );
    }
    return result;
  }

  static String _mapConditionToAssetPath(
    String condition,
    bool isDay, {
    bool isSmall = false,
  }) {
    final folder = isSmall
        ? 'assets/icons/small_icons'
        : 'assets/icons/big_icons';
    final c = condition.toLowerCase();

    // The bundled art set is small (rain, storm, cloud/wind), so several
    // distinct conditions map to the closest-matching icon until more assets
    // are added. Snow/sleet share the precipitation icon as the nearest fit.
    if (c.contains('thunder') || c.contains('storm') || c.contains('tornado')) {
      return '$folder/Tornado.png';
    }
    if (c.contains('rain') ||
        c.contains('drizzle') ||
        c.contains('sleet') ||
        c.contains('snow') ||
        c.contains('ice') ||
        c.contains('blizzard')) {
      return isDay
          ? '$folder/Sun cloud mid rain.png'
          : '$folder/Moon cloud mid rain.png';
    }
    // clear / sunny / cloudy / overcast / fog / mist
    return isDay
        ? '$folder/Sun cloud angled rain.png'
        : '$folder/Moon cloud fast wind.png';
  }

  // --- Coercion helpers ------------------------------------------------------

  /// WeatherAPI reports a clear sky as "Sunny" (its day label) even when it is
  /// night at the location. Swap in "Clear" after dark so the UI never says
  /// "Sunny" at night. Other conditions share the same day/night wording, so
  /// only this one needs correcting.
  static String _nightAwareCondition(String text, bool isDay) {
    if (!isDay && text.trim().toLowerCase() == 'sunny') return 'Clear';
    return text;
  }

  static Map _asMap(dynamic v) => v is Map ? v : const {};

  static String _str(dynamic v, [String fallback = '']) =>
      v is String ? v : fallback;

  /// Like [_toInt] but reports "not present" instead of substituting a value,
  /// for readings the UI must not invent.
  static int? _toIntOrNull(dynamic v) {
    if (v is num) return v.isFinite ? v.toInt() : null;
    if (v is String) return int.tryParse(v);
    return null;
  }

  static int _toInt(dynamic v, [int fallback = 0]) {
    // Guard non-finite: NaN/Infinity.toInt() throws.
    if (v is num) return v.isFinite ? v.toInt() : fallback;
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  static double _toDouble(dynamic v, [double fallback = 0.0]) {
    if (v is num) return v.isFinite ? v.toDouble() : fallback;
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  /// Extracts the hour (0-23) from a `"yyyy-MM-dd HH:mm"` timestamp, tolerating
  /// missing/malformed values.
  static int? _hourOf(dynamic value) {
    if (value is! String) return null;
    final parts = value.split(' ');
    if (parts.length < 2) return null;
    final hm = parts[1].split(':');
    final h = int.tryParse(hm.first);
    if (h == null || h < 0 || h > 23) return null;
    return h;
  }
}
