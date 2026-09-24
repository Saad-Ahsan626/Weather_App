import 'package:flutter_map/flutter_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps flutter_map's on-device tile cache inside Mapbox's terms.
///
/// Mapbox allows map content to be cached on an end user's device, but
/// "caching is limited to thirty (30) days on the same device making the
/// Mapping API request" (Mapbox Product Terms). flutter_map's built-in cache
/// respects each tile's HTTP freshness headers, yet only ever evicts by size —
/// so a tile file could sit on disk indefinitely. Wiping the whole store once
/// it reaches [maxCacheLife] keeps that promise, while still letting the cache
/// do its job (turning it off entirely would re-download tiles on every pan,
/// which costs Mapbox requests).
class MapTileCache {
  MapTileCache._();

  /// Mapbox's on-device caching limit.
  static const Duration maxCacheLife = Duration(days: 30);

  static const String _startedKey = 'map_tile_cache_started_at';

  /// Clears the tile cache if it has been accumulating for [maxCacheLife].
  /// Best-effort: a storage failure just leaves the cache in place.
  static Future<void> enforceRetention() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final int now = DateTime.now().millisecondsSinceEpoch;
      final int? startedAt = prefs.getInt(_startedKey);

      if (startedAt == null) {
        await prefs.setInt(_startedKey, now);
        return;
      }
      if (now - startedAt < maxCacheLife.inMilliseconds) return;

      await BuiltInMapCachingProvider.getOrCreateInstance().destroy(
        deleteCache: true,
      );
      await prefs.setInt(_startedKey, now);
    } catch (_) {
      // Non-fatal: the cache is a convenience, not a requirement.
    }
  }
}
