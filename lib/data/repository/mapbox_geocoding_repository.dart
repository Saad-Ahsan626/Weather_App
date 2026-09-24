import 'dart:convert';

import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/data/models/map_place.dart';
import 'package:weather_app/data/service/mapbox_geocoding_service.dart';

/// Turns Mapbox Geocoding responses into [MapPlace]s for the map picker's
/// search. Mirrors [WeatherRepository]: typed [AppException]s propagate, and
/// anything unexpected is surfaced as a [ServerException].
class MapboxGeocodingRepository {
  final MapboxGeocodingService _service;

  MapboxGeocodingRepository({MapboxGeocodingService? service})
    : _service = service ?? MapboxGeocodingService();

  /// Whether the picker can render/search at all (a public token is present).
  bool get isAvailable => _service.hasKey;

  /// Forward search for [query]. Returns an empty list for too-short queries so
  /// the type-ahead doesn't fire on a single character.
  Future<List<MapPlace>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    try {
      final body = await _service.fetchForwardBody(trimmed);
      return _parse(body);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const ServerException();
    }
  }

  /// Best-effort place name for a coordinate. Currently unused by the UI (the
  /// map's confirm button is a fixed label), kept as the counterpart to
  /// [search] for when a picked pin needs naming.
  Future<String?> reverseName(double lat, double lon) async {
    try {
      final body = await _service.fetchReverseBody(lon, lat);
      final places = _parse(body);
      return places.isNotEmpty ? places.first.name : null;
    } catch (_) {
      return null;
    }
  }

  /// Parses a Geocoding v6 FeatureCollection, defensively skipping any feature
  /// without valid coordinates. v6 puts coordinates as GeoJSON `[lon, lat]`.
  static List<MapPlace> _parse(String body) {
    final decoded = json.decode(body);
    if (decoded is! Map) return const [];
    final features = decoded['features'];
    if (features is! List) return const [];

    final result = <MapPlace>[];
    for (final feature in features) {
      if (feature is! Map) continue;
      final props = feature['properties'];
      final geometry = feature['geometry'];
      if (props is! Map || geometry is! Map) continue;

      final coords = geometry['coordinates'];
      if (coords is! List || coords.length < 2) continue;
      final lon = (coords[0] as num?)?.toDouble();
      final lat = (coords[1] as num?)?.toDouble();
      if (lon == null || lat == null) continue;

      final name = props['name'];
      final full = props['full_address'];
      final placeFormatted = props['place_formatted'];

      result.add(
        MapPlace(
          name: name is String && name.isNotEmpty ? name : 'Selected location',
          address: full is String
              ? full
              : (placeFormatted is String ? placeFormatted : ''),
          lat: lat,
          lon: lon,
        ),
      );
    }
    return result;
  }
}
