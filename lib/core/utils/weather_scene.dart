/// The visual "kind" of scene a weather condition maps to, shared by the home
/// screen and the room-temperature screen so both stay in sync.
enum WeatherSceneKind { clearDay, night, rain, snow, fog }

/// Classifies a WeatherAPI condition string (+ day/night) into a scene kind.
///
/// Rain and any cloud cover ("Partly cloudy" / "Cloudy" / "Overcast") both use
/// the rainy scene; only true fog/mist/haze uses the foggy scene, and only
/// genuinely clear/sunny skies get the day (or night) scene. Matching is
/// keyword-based so the many API variants land on the right kind.
WeatherSceneKind weatherSceneKind(String condition, bool isDay) {
  final String c = condition.toLowerCase();
  bool has(List<String> keys) => keys.any((k) => c.contains(k));

  // Wintry precipitation first, so "sleet"/"ice" don't fall through to rain.
  if (has(['snow', 'blizzard', 'sleet', 'ice'])) return WeatherSceneKind.snow;
  // Rain and cloud/overcast both use the rainy scene.
  if (has(['rain', 'drizzle', 'shower', 'thunder', 'cloud', 'overcast'])) {
    return WeatherSceneKind.rain;
  }
  if (has(['fog', 'mist', 'haze'])) return WeatherSceneKind.fog;
  return isDay ? WeatherSceneKind.clearDay : WeatherSceneKind.night;
}
