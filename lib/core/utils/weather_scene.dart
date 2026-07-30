/// The visual "kind" of scene a weather condition maps to, shared by the home
/// screen and the room-temperature screen so both stay in sync.
enum WeatherSceneKind { clearDay, night, rain, snow, fog, smoke, cloudy }

/// Classifies a WeatherAPI condition string (+ day/night) into a scene kind.
///
/// Rain gets the rainy scene; any cloud cover ("Partly cloudy" / "Cloudy" /
/// "Overcast") gets the cloudy scene (which the mappers then split into a day or
/// night variant); smoke/haze/smog/dust get the smoky scene; fog/mist get the
/// foggy scene; and genuinely clear/sunny skies get the day (or night) scene.
/// Matching is keyword-based so the many API variants land on the right kind.
WeatherSceneKind weatherSceneKind(String condition, bool isDay) {
  final String c = condition.toLowerCase();
  bool has(List<String> keys) => keys.any((k) => c.contains(k));

  // Wintry precipitation first, so "sleet"/"ice" don't fall through to rain.
  if (has(['snow', 'blizzard', 'sleet', 'ice'])) return WeatherSceneKind.snow;
  if (has(['rain', 'drizzle', 'shower', 'thunder'])) {
    return WeatherSceneKind.rain;
  }
  // Smoke/haze/smog/dust get their own hazy scene; checked before fog so a
  // "haze" reading no longer lands on the (whiter) foggy scene.
  if (has(['smoke', 'smog', 'haze', 'dust', 'sand'])) {
    return WeatherSceneKind.smoke;
  }
  if (has(['fog', 'mist'])) return WeatherSceneKind.fog;
  if (has(['cloud', 'overcast'])) return WeatherSceneKind.cloudy;
  return isDay ? WeatherSceneKind.clearDay : WeatherSceneKind.night;
}
