/// A place returned by WeatherAPI's search/autocomplete endpoint, used to power
/// the city-search type-ahead.
class CitySuggestion {
  final String name;
  final String region;
  final String country;
  final double lat;
  final double lon;

  const CitySuggestion({
    required this.name,
    required this.region,
    required this.country,
    required this.lat,
    required this.lon,
  });

  /// Precise `"lat,lon"` query for weather lookups — avoids the ambiguity of
  /// looking a place up by name (e.g. two "Springfield"s resolve differently),
  /// so the exact place the user picked is the one that loads.
  String get query => '$lat,$lon';

  /// Secondary line for the suggestion tile, e.g. "England, United Kingdom".
  String get subtitle =>
      [region, country].where((s) => s.isNotEmpty).join(', ');
}
