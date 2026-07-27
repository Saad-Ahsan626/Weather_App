import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/utils/home_location_store.dart';

class LocationService {
  // Two readings within this distance are treated as "the same place", so
  // ordinary GPS jitter can't re-anchor home (and flip its resolved name). A
  // genuine move beyond it re-anchors.
  static const double _reanchorMeters = 1000;

  /// Checks whether a location fix is currently obtainable **without prompting**
  /// the user — used by the location gate to decide whether to show its
  /// "grant access" message. Throws the same typed exceptions a real lookup
  /// would when the service is off or permission isn't granted; returns
  /// normally when access is already granted.
  Future<void> checkAvailability() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationServicesDisabledException();
    }
    switch (await Geolocator.checkPermission()) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return; // granted
      case LocationPermission.deniedForever:
        throw const LocationPermissionPermanentlyDeniedException();
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        throw const LocationPermissionDeniedException();
    }
  }

  /// Explicitly asks for location permission (the gate's "Grant Access" button).
  /// Surfacing this here keeps all Geolocator calls in one place.
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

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

    // Fast path: a fix the OS already has cached is returned instantly, avoiding
    // a cold GPS start entirely. It's precise enough for city-level weather.
    // Guarded with a short timeout so a device where this native call stalls
    // can't hang the whole launch — we simply fall through to a live lookup.
    try {
      final last = await Geolocator.getLastKnownPosition().timeout(
        const Duration(seconds: 4),
        onTimeout: () => null,
      );
      if (last != null) return last;
    } catch (_) {
      // No cached fix available — fall through to a live lookup.
    }

    // No cached fix: take a live one. The external `.timeout()` in [_liveFix] is
    // the real backstop — geolocator's own `timeLimit` does NOT reliably fire on
    // every device/emulator, so without a hard cap the whole launch can hang
    // forever waiting on a fix that never arrives. Try the fused provider first
    // (fast, uses wifi/cell), then fall back to the platform LocationManager,
    // which still delivers when Google Play Services can't (some emulators and
    // de-Googled devices).
    try {
      return await _liveFix(forceLocationManager: false);
    } catch (_) {
      try {
        return await _liveFix(forceLocationManager: true);
      } catch (_) {
        throw const LocationUnavailableException();
      }
    }
  }

  /// A single live-fix attempt, hard-capped so it can never hang. `medium`
  /// accuracy resolves far faster than `high` and is ample for city-level
  /// weather. On Android, [forceLocationManager] chooses the platform
  /// LocationManager over the fused provider.
  Future<Position> _liveFix({required bool forceLocationManager}) {
    final LocationSettings settings =
        defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.medium,
            forceLocationManager: forceLocationManager,
            timeLimit: const Duration(seconds: 10),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          );
    return Geolocator.getCurrentPosition(
      locationSettings: settings,
    ).timeout(const Duration(seconds: 12));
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
    final anchor = await HomeLocationStore.read();

    if (anchor != null) {
      // Fast path: reuse the stored anchor *immediately* — no GPS wait on the
      // critical path. This is what makes a returning user's launch fast: the
      // first screen no longer blocks on a cold GPS fix. A genuine relocation is
      // picked up by a lightweight background check that re-anchors for the next
      // launch (see [_maybeReanchor]).
      unawaited(_maybeReanchor(anchor));
      return _snap(anchor.lat, anchor.lng);
    }

    // First run only: no anchor yet, so resolve a real fix now (last-known
    // first, else a live medium-accuracy lookup) and anchor it.
    final position = await getCurrentPosition();
    await HomeLocationStore.save(position.latitude, position.longitude);
    return _snap(position.latitude, position.longitude);
  }

  /// Background-only: cheaply checks whether the user has genuinely moved away
  /// from the stored [anchor] and, if so, re-anchors for the *next* launch. Uses
  /// the OS's last-known fix (no cold GPS start) and never blocks the UI or
  /// throws — a failure just leaves the existing anchor in place.
  Future<void> _maybeReanchor(({double lat, double lng}) anchor) async {
    try {
      final position = await Geolocator.getLastKnownPosition().timeout(
        const Duration(seconds: 4),
        onTimeout: () => null,
      );
      if (position == null) return;
      final movedMeters = Geolocator.distanceBetween(
        anchor.lat,
        anchor.lng,
        position.latitude,
        position.longitude,
      );
      if (movedMeters > _reanchorMeters) {
        await HomeLocationStore.save(position.latitude, position.longitude);
      }
    } catch (_) {
      // Non-fatal: keep the current anchor.
    }
  }

  // Rounds to ~1 km (2 decimal places) so jittery reads collapse to one query.
  static String _snap(double lat, double lng) =>
      '${lat.toStringAsFixed(2)},${lng.toStringAsFixed(2)}';
}
