/// The visual "kind" of scene a weather condition maps to, shared by the home
/// screen and the room-temperature screen so both stay in sync.
enum WeatherSceneKind { clearDay, night, rain, snow, fog }

/// Classifies a WeatherAPI condition string (+ day/night) into a scene kind.
///
/// Precipitation types get their own kind regardless of the hour; cloud cover
/// ("Partly cloudy" / "Cloudy" / "Overcast") is grey/foggy by day and night after
/// dark, so only genuinely clear/sunny days get the bright day scene. Matching is
/// keyword-based so the many API variants land on the right kind.
WeatherSceneKind weatherSceneKind(String condition, bool isDay) {
  final String c = condition.toLowerCase();
  bool has(List<String> keys) => keys.any((k) => c.contains(k));

  // Wintry precipitation first, so "sleet"/"ice" don't fall through to rain.
  if (has(['snow', 'blizzard', 'sleet', 'ice'])) return WeatherSceneKind.snow;
  if (has(['rain', 'drizzle', 'shower', 'thunder'])) {
    return WeatherSceneKind.rain;
  }
  if (has(['fog', 'mist', 'haze'])) return WeatherSceneKind.fog;
  if (has(['cloud', 'overcast'])) {
    return isDay ? WeatherSceneKind.fog : WeatherSceneKind.night;
  }
  return isDay ? WeatherSceneKind.clearDay : WeatherSceneKind.night;
}
