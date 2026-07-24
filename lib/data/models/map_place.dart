/// A place returned by Mapbox forward geocoding, used by the map picker's search.
class MapPlace {
  final String name;
  final String address;
  final double lat;
  final double lon;

  const MapPlace({
    required this.name,
    required this.address,
    required this.lat,
    required this.lon,
  });

  /// Precise `"lat,lon"` query for weather lookups — same convention as
  /// `CitySuggestion.query`, so a map pick flows through the existing
  /// `fetchWeatherForCity` / saved-cities path unchanged.
  String get query => '$lat,$lon';

  /// Secondary line for the result tile (e.g. "England, United Kingdom").
  String get subtitle => address;
}
