import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's "home" location as a fixed anchor (raw GPS coordinates).
///
/// Storing the anchor — instead of re-reading GPS on every refresh — is what
/// keeps the resolved place name stable: small GPS jitter near a boundary can
/// otherwise flip a nearby name (e.g. "Kharak" <-> "Kharakvasla"). Reads default
/// to `null` (no anchor yet) if storage is unavailable.
class HomeLocationStore {
  HomeLocationStore._();

  static const String _latKey = 'home_lat';
  static const String _lngKey = 'home_lng';

  /// The saved home anchor, or `null` if none has been stored yet / storage fails.
  static Future<({double lat, double lng})?> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble(_latKey);
      final lng = prefs.getDouble(_lngKey);
      if (lat == null || lng == null) return null;
      return (lat: lat, lng: lng);
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(double lat, double lng) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_latKey, lat);
      await prefs.setDouble(_lngKey, lng);
    } catch (_) {
      // Non-fatal: worst case we re-anchor from GPS on the next launch.
    }
  }
}
