import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/utils/home_location_store.dart';

class LocationService {
  // Two readings within this distance are treated as "the same place", so
  // ordinary GPS jitter can't re-anchor home (and flip its resolved name). A
  // genuine move beyond it re-anchors.
  static const double _reanchorMeters = 1000;

  Future<Position> getCurrentPosition() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServicesDisabledException();
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationPermissionPermanentlyDeniedException();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationPermissionDeniedException();
    }

    try {
      // Give a high-accuracy GPS cold start room to complete (5s was too tight
      // and threw spuriously indoors/on cellular). `timeLimit` also cancels the
      // native request on timeout rather than leaking it like an external
      // `.timeout()` would.
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      throw const LocationUnavailableException();
    } catch (_) {
      throw const LocationUnavailableException();
    }
  }

  /// Resolves a stable `"lat,lng"` query for the user's home location, tolerant
  /// of GPS jitter so it doesn't resolve to a different neighbouring place name
  /// on every read. Three levels of tolerance combine:
  ///   1. **Anchor** — the coordinate is persisted once and reused across
  ///      launches, so home stays put unless the user actually moves.
  ///   2. **Snap** — coordinates are rounded to ~1 km ([_snap]) so tiny drift
  ///      collapses to a single, identical query string.
  ///   3. **Threshold** — a fresh reading only re-anchors when it is more than
  ///      [_reanchorMeters] from the anchor (i.e. a genuine relocation).
  ///
  /// Location/permission failures propagate as typed exceptions from
  /// [getCurrentPosition], exactly as a direct GPS lookup would.
  Future<String> resolveHomeQuery() async {
    final position = await getCurrentPosition();
    final anchor = await HomeLocationStore.read();

    if (anchor != null) {
      final movedMeters = Geolocator.distanceBetween(
        anchor.lat,
        anchor.lng,
        position.latitude,
        position.longitude,
      );
      if (movedMeters <= _reanchorMeters) {
        // Still at the anchored location — reuse it so the name never flips.
        return _snap(anchor.lat, anchor.lng);
      }
    }

    // First run, or moved beyond the threshold: set a fresh anchor.
    await HomeLocationStore.save(position.latitude, position.longitude);
    return _snap(position.latitude, position.longitude);
  }

  // Rounds to ~1 km (2 decimal places) so jittery reads collapse to one query.
  static String _snap(double lat, double lng) =>
      '${lat.toStringAsFixed(2)},${lng.toStringAsFixed(2)}';
}
